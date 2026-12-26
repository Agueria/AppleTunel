import Foundation

public enum HelperCommand: Codable, Equatable, Sendable {
    case snapshot(service: String)
    case applyPAC(service: String, url: String)
    case applyProxies(service: String, url: String, host: String, port: UInt16)
    case restore(NetworkSnapshot)
    case ping

    enum CodingKeys: String, CodingKey {
        case op, service, url, host, port, snapshot
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let op = try container.decode(String.self, forKey: .op)
        switch op {
        case "snapshot":
            self = .snapshot(service: try container.decode(String.self, forKey: .service))
        case "applyPAC":
            self = .applyPAC(
                service: try container.decode(String.self, forKey: .service),
                url: try container.decode(String.self, forKey: .url)
            )
        case "applyProxies":
            self = .applyProxies(
                service: try container.decode(String.self, forKey: .service),
                url: try container.decode(String.self, forKey: .url),
                host: try container.decode(String.self, forKey: .host),
                port: try container.decode(UInt16.self, forKey: .port)
            )
        case "restore":
            self = .restore(try container.decode(NetworkSnapshot.self, forKey: .snapshot))
        case "ping":
            self = .ping
        default:
            throw DecodingError.dataCorruptedError(forKey: .op, in: container, debugDescription: "unknown op")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .snapshot(let service):
            try container.encode("snapshot", forKey: .op)
            try container.encode(service, forKey: .service)
        case .applyPAC(let service, let url):
            try container.encode("applyPAC", forKey: .op)
            try container.encode(service, forKey: .service)
            try container.encode(url, forKey: .url)
        case .applyProxies(let service, let url, let host, let port):
            try container.encode("applyProxies", forKey: .op)
            try container.encode(service, forKey: .service)
            try container.encode(url, forKey: .url)
            try container.encode(host, forKey: .host)
            try container.encode(port, forKey: .port)
        case .restore(let snapshot):
            try container.encode("restore", forKey: .op)
            try container.encode(snapshot, forKey: .snapshot)
        case .ping:
            try container.encode("ping", forKey: .op)
        }
    }
}

public struct HelperResponse: Codable, Equatable, Sendable {
    public var ok: Bool
    public var message: String
    public var snapshot: NetworkSnapshot?

    public init(ok: Bool, message: String, snapshot: NetworkSnapshot? = nil) {
        self.ok = ok
        self.message = message
        self.snapshot = snapshot
    }
}

public enum HelperExecutor {
    public static func run(_ command: HelperCommand, configurator: NetworkConfigurator = NetworkConfigurator()) -> HelperResponse {
        do {
            switch command {
            case .ping:
                return HelperResponse(ok: true, message: "pong")
            case .snapshot(let service):
                let snapshot = try configurator.snapshot(service: service)
                return HelperResponse(ok: true, message: "snapshot", snapshot: snapshot)
            case .applyPAC(let service, let url):
                let listening = ProxyServer.isListening(port: 19_473)
                try configurator.enablePAC(service: service, pacURL: url, proxyListening: listening)
                return HelperResponse(ok: true, message: "pac-enabled")
            case .applyProxies(let service, let url, let host, let port):
                let listening = ProxyServer.isListening(port: port)
                try configurator.enableAppProxies(
                    service: service,
                    pacURL: url,
                    host: host,
                    port: port,
                    proxyListening: listening
                )
                return HelperResponse(ok: true, message: "proxies-enabled")
            case .restore(let snapshot):
                try configurator.restore(snapshot)
                return HelperResponse(ok: true, message: "restored")
            }
        } catch {
            return HelperResponse(ok: false, message: String(describing: error))
        }
    }
}
