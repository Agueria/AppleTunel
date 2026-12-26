import Foundation

enum HTTPMessage {
    static func body(from response: Data) -> Data? {
        guard let range = response.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        return Data(response[range.upperBound...])
    }
}
