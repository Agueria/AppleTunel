import Foundation

public enum HTTPProxyParser {
    public static func parse(_ data: Data) throws -> ProxyTarget {
        guard let headerEnd = data.range(of: Data("\r\n\r\n".utf8)) else {
            throw ConnectParser.ParseError.incomplete
        }
        let header = String(decoding: data[..<headerEnd.lowerBound], as: UTF8.self)
        let lines = header.split(separator: "\r\n", omittingEmptySubsequences: false)
        guard let requestLine = lines.first else {
            throw ConnectParser.ParseError.notConnect
        }
        let parts = requestLine.split(separator: " ")
        guard parts.count >= 2 else { throw ConnectParser.ParseError.notConnect }

        let method = parts[0].uppercased()
        if method == "CONNECT" {
            return try ConnectParser.parseHostPort(String(parts[1]), defaultPort: 443)
        }

        let target = String(parts[1])
        if let url = URL(string: target), let host = url.host {
            let defaultPort: UInt16 = url.scheme?.lowercased() == "https" ? 443 : 80
            let port = url.port.map(UInt16.init) ?? defaultPort
            return ProxyTarget(host: host, port: port)
        }

        if let hostLine = lines.first(where: { $0.lowercased().hasPrefix("host:") }) {
            let value = hostLine.dropFirst(5).trimmingCharacters(in: .whitespaces)
            return try ConnectParser.parseHostPort(value, defaultPort: 80)
        }

        throw ConnectParser.ParseError.invalidTarget
    }
}
