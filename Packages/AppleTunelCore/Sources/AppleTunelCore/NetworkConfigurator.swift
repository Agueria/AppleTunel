import Foundation

public struct NetworkConfigurator: Sendable {
    public enum ConfigError: Error, Equatable {
        case commandFailed(String)
        case proxyNotListening
        case missingSnapshot
        case helperRejected
    }

    public var runner: @Sendable ([String]) throws -> String

    public init(runner: @escaping @Sendable ([String]) throws -> String = NetworkConfigurator.runNetworkSetup) {
        self.runner = runner
    }

    public func primaryService() throws -> String {
        let services = try activeServices()
        if services.contains("Wi-Fi") { return "Wi-Fi" }
        guard let first = services.first else {
            throw ConfigError.commandFailed("no network service")
        }
        return first
    }

    public func activeServices() throws -> [String] {
        let services = NetworkServiceList.parse(try runner(["-listallnetworkservices"]))
        if services.isEmpty {
            throw ConfigError.commandFailed("no network service")
        }
        return services
    }

    public func snapshotAll() throws -> NetworkSnapshotBundle {
        let snapshots = try activeServices().map { try snapshot(service: $0) }
        return NetworkSnapshotBundle(snapshots: snapshots)
    }

    public func snapshot(service: String) throws -> NetworkSnapshot {
        let auto = NetworkSetupParser.autoProxy(try runner(["-getautoproxyurl", service]))
        let socks = NetworkSetupParser.proxy(try runner(["-getsocksfirewallproxy", service]))
        let https = NetworkSetupParser.proxy(try runner(["-getsecurewebproxy", service]))
        let web = NetworkSetupParser.proxy(try runner(["-getwebproxy", service]))
        let dns = NetworkSetupParser.dnsServers(try runner(["-getdnsservers", service]))
        return NetworkSnapshot(
            service: service,
            autoProxyEnabled: auto.enabled,
            autoProxyURL: auto.url,
            socksEnabled: socks.enabled,
            socksHost: socks.host,
            socksPort: socks.port,
            httpsEnabled: https.enabled,
            httpsHost: https.host,
            httpsPort: https.port,
            webEnabled: web.enabled,
            webHost: web.host,
            webPort: web.port,
            dnsServers: dns
        )
    }

    public func enablePAC(service: String, pacURL: String, proxyListening: Bool) throws {
        guard PACSafety.canEnable(proxyListening: proxyListening) else {
            throw ConfigError.proxyNotListening
        }
        _ = try runner(["-setautoproxyurl", service, pacURL])
        _ = try runner(["-setautoproxystate", service, "on"])
    }

    public func enablePACOnAllServices(pacURL: String, proxyListening: Bool) throws {
        for service in try activeServices() {
            try enablePAC(service: service, pacURL: pacURL, proxyListening: proxyListening)
        }
    }

    public func enableAppProxies(
        service: String,
        pacURL: String,
        host: String,
        port: UInt16,
        proxyListening: Bool
    ) throws {
        try enablePAC(service: service, pacURL: pacURL, proxyListening: proxyListening)
        let portValue = String(port)
        _ = try runner(["-setwebproxy", service, host, portValue])
        _ = try runner(["-setwebproxystate", service, "on"])
        _ = try runner(["-setsecurewebproxy", service, host, portValue])
        _ = try runner(["-setsecurewebproxystate", service, "on"])
        _ = try runner(["-setsocksfirewallproxy", service, host, portValue])
        _ = try runner(["-setsocksfirewallproxystate", service, "on"])
    }

    public func enableAppProxiesOnAllServices(
        pacURL: String,
        host: String,
        port: UInt16,
        proxyListening: Bool
    ) throws {
        for service in try activeServices() {
            try enableAppProxies(
                service: service,
                pacURL: pacURL,
                host: host,
                port: port,
                proxyListening: proxyListening
            )
        }
    }

    public func restore(_ bundle: NetworkSnapshotBundle?) throws {
        guard let bundle else { throw ConfigError.missingSnapshot }
        for snapshot in bundle.snapshots {
            try restore(snapshot)
        }
    }

    public func restore(_ snapshot: NetworkSnapshot?) throws {
        guard let snapshot else { throw ConfigError.missingSnapshot }
        if snapshot.autoProxyURL.isEmpty {
            _ = try runner(["-setautoproxystate", snapshot.service, "off"])
        } else {
            _ = try runner(["-setautoproxyurl", snapshot.service, snapshot.autoProxyURL])
            _ = try runner(["-setautoproxystate", snapshot.service, snapshot.autoProxyEnabled ? "on" : "off"])
        }
        if snapshot.socksEnabled {
            _ = try runner(["-setsocksfirewallproxy", snapshot.service, snapshot.socksHost, String(snapshot.socksPort)])
            _ = try runner(["-setsocksfirewallproxystate", snapshot.service, "on"])
        } else {
            _ = try runner(["-setsocksfirewallproxystate", snapshot.service, "off"])
        }
        if snapshot.httpsEnabled {
            _ = try runner(["-setsecurewebproxy", snapshot.service, snapshot.httpsHost, String(snapshot.httpsPort)])
            _ = try runner(["-setsecurewebproxystate", snapshot.service, "on"])
        } else {
            _ = try runner(["-setsecurewebproxystate", snapshot.service, "off"])
        }
        if snapshot.webEnabled {
            _ = try runner(["-setwebproxy", snapshot.service, snapshot.webHost, String(snapshot.webPort)])
            _ = try runner(["-setwebproxystate", snapshot.service, "on"])
        } else {
            _ = try runner(["-setwebproxystate", snapshot.service, "off"])
        }
        if snapshot.dnsServers.isEmpty {
            _ = try runner(["-setdnsservers", snapshot.service, "Empty"])
        } else {
            _ = try runner(["-setdnsservers", snapshot.service] + snapshot.dnsServers)
        }
    }

    public static func runNetworkSetup(_ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/networksetup")
        process.arguments = arguments
        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()
        let output = String(decoding: stdout.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        if process.terminationStatus != 0 {
            let error = String(decoding: stderr.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            throw ConfigError.commandFailed(error.isEmpty ? output : error)
        }
        return output
    }
}
