import Foundation

public struct NetworkSnapshot: Equatable, Codable, Sendable {
    public var service: String
    public var autoProxyEnabled: Bool
    public var autoProxyURL: String
    public var socksEnabled: Bool
    public var socksHost: String
    public var socksPort: Int
    public var httpsEnabled: Bool
    public var httpsHost: String
    public var httpsPort: Int
    public var webEnabled: Bool
    public var webHost: String
    public var webPort: Int
    public var dnsServers: [String]

    public init(
        service: String,
        autoProxyEnabled: Bool,
        autoProxyURL: String,
        socksEnabled: Bool,
        socksHost: String,
        socksPort: Int,
        httpsEnabled: Bool,
        httpsHost: String,
        httpsPort: Int,
        webEnabled: Bool = false,
        webHost: String = "",
        webPort: Int = 0,
        dnsServers: [String]
    ) {
        self.service = service
        self.autoProxyEnabled = autoProxyEnabled
        self.autoProxyURL = autoProxyURL
        self.socksEnabled = socksEnabled
        self.socksHost = socksHost
        self.socksPort = socksPort
        self.httpsEnabled = httpsEnabled
        self.httpsHost = httpsHost
        self.httpsPort = httpsPort
        self.webEnabled = webEnabled
        self.webHost = webHost
        self.webPort = webPort
        self.dnsServers = dnsServers
    }

    public enum SnapshotError: Error, Equatable {
        case corrupt
    }

    enum CodingKeys: String, CodingKey {
        case service, autoProxyEnabled, autoProxyURL
        case socksEnabled, socksHost, socksPort
        case httpsEnabled, httpsHost, httpsPort
        case webEnabled, webHost, webPort
        case dnsServers
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        service = try container.decode(String.self, forKey: .service)
        autoProxyEnabled = try container.decode(Bool.self, forKey: .autoProxyEnabled)
        autoProxyURL = try container.decode(String.self, forKey: .autoProxyURL)
        socksEnabled = try container.decode(Bool.self, forKey: .socksEnabled)
        socksHost = try container.decode(String.self, forKey: .socksHost)
        socksPort = try container.decode(Int.self, forKey: .socksPort)
        httpsEnabled = try container.decode(Bool.self, forKey: .httpsEnabled)
        httpsHost = try container.decode(String.self, forKey: .httpsHost)
        httpsPort = try container.decode(Int.self, forKey: .httpsPort)
        webEnabled = try container.decodeIfPresent(Bool.self, forKey: .webEnabled) ?? false
        webHost = try container.decodeIfPresent(String.self, forKey: .webHost) ?? ""
        webPort = try container.decodeIfPresent(Int.self, forKey: .webPort) ?? 0
        dnsServers = try container.decode([String].self, forKey: .dnsServers)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(service, forKey: .service)
        try container.encode(autoProxyEnabled, forKey: .autoProxyEnabled)
        try container.encode(autoProxyURL, forKey: .autoProxyURL)
        try container.encode(socksEnabled, forKey: .socksEnabled)
        try container.encode(socksHost, forKey: .socksHost)
        try container.encode(socksPort, forKey: .socksPort)
        try container.encode(httpsEnabled, forKey: .httpsEnabled)
        try container.encode(httpsHost, forKey: .httpsHost)
        try container.encode(httpsPort, forKey: .httpsPort)
        try container.encode(webEnabled, forKey: .webEnabled)
        try container.encode(webHost, forKey: .webHost)
        try container.encode(webPort, forKey: .webPort)
        try container.encode(dnsServers, forKey: .dnsServers)
    }

    public func encode() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> NetworkSnapshot {
        do {
            return try JSONDecoder().decode(NetworkSnapshot.self, from: data)
        } catch {
            throw SnapshotError.corrupt
        }
    }
}
