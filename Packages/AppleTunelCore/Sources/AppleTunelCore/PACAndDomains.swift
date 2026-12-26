import Foundation

public enum PACGenerator {
    public static func make(proxyHost: String, proxyPort: UInt16, exclusions: [String]) -> String {
        let checks = exclusions.map { domain -> String in
            let escaped = domain.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
            return """
                    if (host === "\(escaped)" || dnsDomainIs(host, ".\(escaped)")) return "DIRECT";
            """
        }.joined(separator: "\n")

        return """
        function FindProxyForURL(url, host) {
            if (!host) return "DIRECT";
            host = host.toLowerCase();
            if (isPlainHostName(host) || host === "localhost" || host === "127.0.0.1" || host === "::1") return "DIRECT";
            if (shExpMatch(host, "127.*") || shExpMatch(host, "10.*") || shExpMatch(host, "192.168.*") || shExpMatch(host, "169.254.*")) return "DIRECT";
        \(checks)
            return "PROXY \(proxyHost):\(proxyPort); SOCKS5 \(proxyHost):\(proxyPort)";
        }

        """
    }
}

public struct DomainList: Equatable, Sendable {
    public private(set) var domains: [String]

    public init(_ domains: [String]) {
        self.domains = domains
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    }

    public func contains(_ host: String) -> Bool {
        let value = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return domains.contains { domain in
            value == domain || value.hasSuffix("." + domain)
        }
    }
}

public enum DefaultExclusions {
    public static let domains = ["sahibinden.com", "vercel.com"]
}
