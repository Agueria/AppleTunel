import Foundation

public enum FlowPolicy {
    public static func shouldIntercept(host: String, port: UInt16, exclusions: DomainList) -> Bool {
        let value = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !value.isEmpty else { return false }
        if value == "localhost" || value == "127.0.0.1" || value == "::1" { return false }
        if value.hasPrefix("127.") || value.hasPrefix("10.") || value.hasPrefix("192.168.") || value.hasPrefix("169.254.") {
            return false
        }
        if exclusions.contains(value) { return false }
        return port == 80 || port == 443
    }
}

public enum HandshakeProbe {
    public static func looksSuccessful(_ data: Data) -> Bool {
        guard let first = data.first else { return false }
        return first == 0x16 || first == 0x14 || first == 0x17
    }
}
