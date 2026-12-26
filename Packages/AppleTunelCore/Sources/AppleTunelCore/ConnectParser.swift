import Foundation

public struct ProxyTarget: Equatable, Sendable {
    public var host: String
    public var port: UInt16

    public init(host: String, port: UInt16) {
        self.host = host
        self.port = port
    }
}

public enum ConnectParser {
    public enum ParseError: Error, Equatable {
        case incomplete
        case notConnect
        case invalidTarget
    }

    public static func parse(_ data: Data) throws -> ProxyTarget {
        guard let headerEnd = data.range(of: Data("\r\n\r\n".utf8)) else {
            throw ParseError.incomplete
        }
        let header = String(decoding: data[..<headerEnd.lowerBound], as: UTF8.self)
        let lines = header.split(separator: "\r\n", omittingEmptySubsequences: false)
        guard let requestLine = lines.first else {
            throw ParseError.notConnect
        }
        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2, parts[0].uppercased() == "CONNECT" else {
            throw ParseError.notConnect
        }
        return try parseHostPort(String(parts[1]), defaultPort: 443)
    }

    public static func parseHostPort(_ value: String, defaultPort: UInt16) throws -> ProxyTarget {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ParseError.invalidTarget }

        if trimmed.hasPrefix("["), let end = trimmed.firstIndex(of: "]") {
            let host = String(trimmed[trimmed.index(after: trimmed.startIndex)..<end])
            let rest = trimmed[trimmed.index(after: end)...]
            if rest.hasPrefix(":"), let port = UInt16(rest.dropFirst()) {
                return ProxyTarget(host: host, port: port)
            }
            return ProxyTarget(host: host, port: defaultPort)
        }

        if let colon = trimmed.lastIndex(of: ":"),
           trimmed[trimmed.index(after: colon)...].allSatisfy(\.isNumber),
           let port = UInt16(trimmed[trimmed.index(after: colon)...]),
           trimmed[..<colon].contains(".") || trimmed[..<colon].allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" })
        {
            let host = String(trimmed[..<colon])
            guard !host.isEmpty else { throw ParseError.invalidTarget }
            return ProxyTarget(host: host, port: port)
        }

        return ProxyTarget(host: trimmed, port: defaultPort)
    }
}
