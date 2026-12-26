import Foundation

public enum NetworkSetupParser {
    public struct AutoProxy: Equatable, Sendable {
        public var enabled: Bool
        public var url: String
    }

    public struct Proxy: Equatable, Sendable {
        public var enabled: Bool
        public var host: String
        public var port: Int
    }

    public static func autoProxy(_ output: String) -> AutoProxy {
        var url = ""
        var enabled = false
        for line in output.split(whereSeparator: \.isNewline) {
            let text = String(line)
            if text.lowercased().hasPrefix("url:") {
                let value = text.dropFirst(4).trimmingCharacters(in: .whitespaces)
                url = value == "(null)" ? "" : value
            } else if text.lowercased().hasPrefix("enabled:") {
                enabled = text.lowercased().contains("yes")
            }
        }
        return AutoProxy(enabled: enabled, url: url)
    }

    public static func proxy(_ output: String) -> Proxy {
        var enabled = false
        var host = ""
        var port = 0
        for line in output.split(whereSeparator: \.isNewline) {
            let text = String(line)
            let lower = text.lowercased()
            if lower.hasPrefix("enabled:") {
                enabled = lower.contains("yes")
            } else if lower.hasPrefix("server:") {
                host = text.dropFirst(7).trimmingCharacters(in: .whitespaces)
            } else if lower.hasPrefix("port:") {
                port = Int(text.dropFirst(5).trimmingCharacters(in: .whitespaces)) ?? 0
            }
        }
        return Proxy(enabled: enabled, host: host, port: port)
    }

    public static func dnsServers(_ output: String) -> [String] {
        output
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { line in
                !line.isEmpty && line.range(of: #"^\d{1,3}(\.\d{1,3}){3}$"#, options: .regularExpression) != nil
                    || line.contains(":")
            }
    }
}
