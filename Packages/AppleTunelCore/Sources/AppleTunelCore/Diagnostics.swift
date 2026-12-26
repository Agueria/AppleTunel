import Darwin
import Foundation

public struct DiagnosticReport: Equatable, Sendable {
    public var lines: [String]

    public init(lines: [String]) {
        self.lines = lines
    }

    public var text: String { lines.joined(separator: "\n") }
}

public struct DiagnosticFinding: Equatable, Sendable {
    public var host: String
    public var verdict: String

    public init(host: String, verdict: String) {
        self.host = host
        self.verdict = verdict
    }
}

public enum Diagnostics {
    public static func classifyTLSFailure(directOK: Bool, proxiedOK: Bool, dns: DNSPoison.Comparison) -> String {
        if directOK && !proxiedOK {
            return "proxy"
        }
        if dns == .poisoned && !directOK && proxiedOK {
            return "dns"
        }
        if !directOK && proxiedOK {
            return "dpi"
        }
        if !directOK && !proxiedOK {
            return dns == .poisoned ? "dns" : "method"
        }
        return "ok"
    }

    public static func classifyQUIC(curlSupportsHTTP3: Bool, directOK: Bool, proxiedOK: Bool) -> String {
        if !curlSupportsHTTP3 { return "unsupported" }
        if directOK { return "direct" }
        if proxiedOK { return "proxy-irrelevant" }
        return "blocked"
    }

    public static func findings(from report: DiagnosticReport) -> [DiagnosticFinding] {
        report.lines.compactMap { line in
            let parts = line.split(separator: " ")
            guard parts.count >= 3, let verdictPart = parts.first(where: { $0.hasPrefix("verdict=") }) else {
                return nil
            }
            let host = String(parts[0]).lowercased()
            let verdict = String(verdictPart.dropFirst("verdict=".count))
            guard !host.isEmpty, host.contains(".") else { return nil }
            return DiagnosticFinding(host: host, verdict: verdict)
        }
    }

    public static func exclusionSuggestions(from findings: [DiagnosticFinding]) -> [String] {
        var seen = Set<String>()
        var hosts: [String] = []
        for finding in findings {
            let host = finding.host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard ["proxy", "method", "dns"].contains(finding.verdict), !host.isEmpty, !seen.contains(host) else {
                continue
            }
            seen.insert(host)
            hosts.append(host)
        }
        return hosts
    }

    public static func run(
        proxyPort: UInt16,
        method: DesyncMethod
    ) async -> DiagnosticReport {
        var lines: [String] = []
        let hosts = [
            ("discord.com", false),
            ("updates.discord.com", true),
            ("example.com", false),
            ("sahibinden.com", false)
        ]

        for (host, tls12) in hosts {
            let system4 = SystemDNS.addresses(for: host, family: AF_INET)
            let system6 = SystemDNS.addresses(for: host, family: AF_INET6)
            let doh4 = (try? await DoHClient.resolve(host)) ?? []
            let doh6 = (try? await DoHClient.resolveAAAA(host)) ?? []
            let families = DNSPoison.familyReport(
                systemIPv4: system4,
                dohIPv4: doh4,
                systemIPv6: system6,
                dohIPv6: doh6
            )
            let direct = await HTTPSProbe.check(host: host, tls12: tls12, proxyPort: nil)
            let proxied = await HTTPSProbe.check(host: host, tls12: tls12, proxyPort: proxyPort)
            let verdict = classifyTLSFailure(directOK: direct, proxiedOK: proxied, dns: families.combined)
            let tlsLabel = tls12 ? "TLS1.2" : "TLS"
            lines.append(
                "\(host) \(tlsLabel) dns4=\(families.ipv4) dns6=\(families.ipv6) dns=\(families.combined) direct=\(direct) proxy=\(proxied) verdict=\(verdict) method=\(method.rawValue)"
            )
        }

        let listening = ProxyServer.isListening(port: proxyPort)
        lines.append("proxyListening=\(listening) port=\(proxyPort)")

        let http3 = QUICProbe.curlSupportsHTTP3()
        let quicDirect = http3 ? await QUICProbe.check(host: "discord.com", proxyPort: nil) : false
        let quicProxy = http3 ? await QUICProbe.check(host: "discord.com", proxyPort: proxyPort) : false
        let quicVerdict = classifyQUIC(curlSupportsHTTP3: http3, directOK: quicDirect, proxiedOK: quicProxy)
        lines.append("discord.com QUIC/HTTP3 curlHTTP3=\(http3) direct=\(quicDirect) proxy=\(quicProxy) verdict=\(quicVerdict)")
        if quicVerdict == "direct" {
            lines.append("note=PAC UDP/QUIC yakalamaz; tarayici HTTP/3 ile dogrudan gidebilir")
        }
        return DiagnosticReport(lines: lines)
    }
}

enum QUICProbe {
    static func curlSupportsHTTP3() -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/curl")
        process.arguments = ["--version"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            return CurlFeatures.supportsHTTP3(versionOutput: text)
        } catch {
            return false
        }
    }

    static func check(host: String, proxyPort: UInt16?) async -> Bool {
        await HTTPSProbe.check(host: host, tls12: false, proxyPort: proxyPort, http3Only: true)
    }
}

enum SystemDNS {
    static func addresses(for host: String) -> [String] {
        addresses(for: host, family: AF_INET)
    }

    static func addresses(for host: String, family: Int32) -> [String] {
        var hints = addrinfo(
            ai_flags: 0,
            ai_family: family,
            ai_socktype: SOCK_STREAM,
            ai_protocol: 0,
            ai_addrlen: 0,
            ai_canonname: nil,
            ai_addr: nil,
            ai_next: nil
        )
        var result: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, nil, &hints, &result) == 0, let first = result else {
            return []
        }
        defer { freeaddrinfo(first) }
        var addresses: [String] = []
        var pointer: UnsafeMutablePointer<addrinfo>? = first
        while let info = pointer {
            if info.pointee.ai_family == AF_INET {
                var addr = info.pointee.ai_addr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee }
                var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                inet_ntop(AF_INET, &addr.sin_addr, &buffer, socklen_t(INET_ADDRSTRLEN))
                let utf8 = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
                addresses.append(String(decoding: utf8, as: UTF8.self))
            } else if info.pointee.ai_family == AF_INET6 {
                var addr = info.pointee.ai_addr.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) { $0.pointee }
                var buffer = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN))
                inet_ntop(AF_INET6, &addr.sin6_addr, &buffer, socklen_t(INET6_ADDRSTRLEN))
                let utf8 = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
                addresses.append(String(decoding: utf8, as: UTF8.self))
            }
            pointer = info.pointee.ai_next
        }
        return addresses
    }
}

enum HTTPSProbe {
    static func check(host: String, tls12: Bool, proxyPort: UInt16?, http3Only: Bool = false) async -> Bool {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(returning: checkSync(host: host, tls12: tls12, proxyPort: proxyPort, http3Only: http3Only))
            }
        }
    }

    private static func checkSync(host: String, tls12: Bool, proxyPort: UInt16?, http3Only: Bool = false) -> Bool {
        var args = ["-sI", "-o", "/dev/null", "-w", "%{http_code}", "--max-time", "8"]
        if tls12 {
            args += ["--tls-max", "1.2"]
        }
        if http3Only {
            args += ["--http3-only"]
        }
        if let proxyPort {
            args += ["--proxy", "http://127.0.0.1:\(proxyPort)"]
        } else {
            args += ["--noproxy", "*"]
        }
        args.append("https://\(host)")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/curl")
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let code = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            return process.terminationStatus == 0 && code != "000" && !code.isEmpty
        } catch {
            return false
        }
    }
}
