import Foundation

public enum DoHClient {
    public static let requestTimeout: TimeInterval = 5

    public enum ClientError: Error, Equatable {
        case invalidJSON
        case noAddresses
        case transport(String)
    }

    public struct Server: Equatable, Sendable {
        public var name: String
        public var ip: String
        public var tlsName: String
        public var path: String

        public init(name: String, ip: String, tlsName: String, path: String = "/dns-query") {
            self.name = name
            self.ip = ip
            self.tlsName = tlsName
            self.path = path
        }
    }

    public static let defaultServers = [
        Server(name: "Cloudflare", ip: "1.1.1.1", tlsName: "cloudflare-dns.com"),
        Server(name: "Quad9", ip: "9.9.9.9", tlsName: "dns.quad9.net")
    ]

    public static func parseJSON(_ data: Data, types: [Int] = [1]) throws -> [String] {
        guard
            let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            throw ClientError.invalidJSON
        }
        let answers = object["Answer"] as? [[String: Any]] ?? []
        let addresses = answers.compactMap { answer -> String? in
            guard let type = answer["type"] as? Int, types.contains(type), let data = answer["data"] as? String else {
                return nil
            }
            return data
        }
        if addresses.isEmpty { throw ClientError.noAddresses }
        return addresses
    }

    public static func resolve(_ host: String, servers: [Server] = preferredServers()) async throws -> [String] {
        var lastError: Error = ClientError.noAddresses
        for server in servers {
            do {
                let addresses = try await resolve(host, server: server, type: "A")
                remember(server)
                return addresses
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    public static func resolveAAAA(_ host: String, servers: [Server] = preferredServers()) async throws -> [String] {
        var lastError: Error = ClientError.noAddresses
        for server in servers {
            do {
                let addresses = try await resolve(host, server: server, type: "AAAA")
                remember(server)
                return addresses
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    public static func resolveAll(_ host: String, servers: [Server] = preferredServers()) async throws -> [String] {
        let ipv4 = (try? await resolve(host, servers: servers)) ?? []
        var ipv6: [String] = []
        for server in servers {
            if let addresses = try? await resolve(host, server: server, type: "AAAA") {
                ipv6 = addresses
                break
            }
        }
        let combined = ipv4 + ipv6
        if combined.isEmpty { throw ClientError.noAddresses }
        return combined
    }

    public static func preferredServers() -> [Server] {
        guard
            let cached = try? String(contentsOf: AppPaths.dohCacheFile, encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines),
            let match = defaultServers.first(where: { $0.name == cached })
        else {
            return defaultServers
        }
        return [match] + defaultServers.filter { $0.name != match.name }
    }

    public static func resolve(_ host: String, server: Server) async throws -> [String] {
        try await resolve(host, server: server, type: "A")
    }

    public static func resolve(_ host: String, server: Server, type: String) async throws -> [String] {
        let encoded = host.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? host
        let request = """
        GET \(server.path)?name=\(encoded)&type=\(type) HTTP/1.1\r
        Host: \(server.tlsName)\r
        Accept: application/dns-json\r
        Connection: close\r
        \r

        """
        let response = try await TLSSocket.httpsGET(
            ip: server.ip,
            port: 443,
            serverName: server.tlsName,
            request: request
        )
        guard let body = HTTPMessage.body(from: response) else {
            throw ClientError.transport("empty DoH body")
        }
        let types = type == "AAAA" ? [28] : [1]
        return try parseJSON(body, types: types)
    }

    private static func remember(_ server: Server) {
        try? AppPaths.ensureSupportDirectory()
        try? server.name.write(to: AppPaths.dohCacheFile, atomically: true, encoding: .utf8)
    }
}

public enum DNSPoison {
    public enum Comparison: Equatable, Sendable {
        case ok
        case poisoned
        case unresolved
    }

    public static let knownBlockAddresses: Set<String> = ["195.175.254.2"]

    public static func isBlockAddress(_ address: String) -> Bool {
        knownBlockAddresses.contains(address)
    }

    public static func compare(systemAddresses: [String], dohAddresses: [String]) -> Comparison {
        if systemAddresses.isEmpty && dohAddresses.isEmpty { return .unresolved }
        if systemAddresses.contains(where: isBlockAddress) { return .poisoned }
        if !dohAddresses.isEmpty && Set(systemAddresses).isDisjoint(with: Set(dohAddresses)) {
            return .poisoned
        }
        return .ok
    }

    public struct FamilyReport: Equatable, Sendable {
        public var ipv4: Comparison
        public var ipv6: Comparison

        public init(ipv4: Comparison, ipv6: Comparison) {
            self.ipv4 = ipv4
            self.ipv6 = ipv6
        }

        public var combined: Comparison {
            if ipv4 == .poisoned || ipv6 == .poisoned { return .poisoned }
            if ipv4 == .ok || ipv6 == .ok { return .ok }
            return .unresolved
        }
    }

    public static func familyReport(
        systemIPv4: [String],
        dohIPv4: [String],
        systemIPv6: [String],
        dohIPv6: [String]
    ) -> FamilyReport {
        FamilyReport(
            ipv4: compare(systemAddresses: systemIPv4, dohAddresses: dohIPv4),
            ipv6: compare(systemAddresses: systemIPv6, dohAddresses: dohIPv6)
        )
    }
}
