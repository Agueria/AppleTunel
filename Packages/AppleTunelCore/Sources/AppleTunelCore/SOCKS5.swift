import Foundation

enum SOCKS5 {
    enum ParseError: Error, Equatable {
        case truncated
        case unsupported
    }

    static func parseConnectRequest(_ data: Data) throws -> ProxyTarget {
        guard data.count >= 4 else { throw ParseError.truncated }
        guard data[data.startIndex] == 0x05, data[data.startIndex + 1] == 0x01 else {
            throw ParseError.unsupported
        }
        let atyp = data[data.startIndex + 3]
        var offset = data.startIndex + 4
        let host: String
        switch atyp {
        case 0x01:
            guard data.count >= 10 else { throw ParseError.truncated }
            host = (0..<4).map { String(data[offset + $0]) }.joined(separator: ".")
            offset += 4
        case 0x03:
            guard data.count >= 5 else { throw ParseError.truncated }
            let length = Int(data[offset])
            offset += 1
            guard data.count >= 5 + length + 2 else { throw ParseError.truncated }
            host = String(decoding: data[offset..<(offset + length)], as: UTF8.self)
            offset += length
        case 0x04:
            guard data.count >= 22 else { throw ParseError.truncated }
            host = ipv6String(Array(data[offset..<(offset + 16)]))
            offset += 16
        default:
            throw ParseError.unsupported
        }
        guard data.count >= (offset - data.startIndex) + 2 else { throw ParseError.truncated }
        let port = UInt16(data[offset]) << 8 | UInt16(data[offset + 1])
        return ProxyTarget(host: host, port: port)
    }

    static func readTarget(from fd: Int32) throws -> ProxyTarget {
        var header = [UInt8](repeating: 0, count: 2)
        try SocketIO.readExact(fd, into: &header)
        guard header[0] == 0x05 else { throw ParseError.unsupported }
        let methodCount = Int(header[1])
        var methods = [UInt8](repeating: 0, count: methodCount)
        try SocketIO.readExact(fd, into: &methods)
        try SocketIO.writeAll(fd, Data([0x05, 0x00]))

        var request = [UInt8](repeating: 0, count: 4)
        try SocketIO.readExact(fd, into: &request)
        guard request[0] == 0x05, request[1] == 0x01 else { throw ParseError.unsupported }

        let host: String
        switch request[3] {
        case 0x01:
            var addr = [UInt8](repeating: 0, count: 4)
            try SocketIO.readExact(fd, into: &addr)
            host = addr.map(String.init).joined(separator: ".")
        case 0x03:
            var lengthByte = [UInt8](repeating: 0, count: 1)
            try SocketIO.readExact(fd, into: &lengthByte)
            var name = [UInt8](repeating: 0, count: Int(lengthByte[0]))
            try SocketIO.readExact(fd, into: &name)
            host = String(decoding: name, as: UTF8.self)
        case 0x04:
            var addr = [UInt8](repeating: 0, count: 16)
            try SocketIO.readExact(fd, into: &addr)
            host = ipv6String(addr)
        default:
            throw ParseError.unsupported
        }

        var portBytes = [UInt8](repeating: 0, count: 2)
        try SocketIO.readExact(fd, into: &portBytes)
        let port = UInt16(portBytes[0]) << 8 | UInt16(portBytes[1])
        return ProxyTarget(host: host, port: port)
    }

    static func writeSuccess(_ fd: Int32) throws {
        try SocketIO.writeAll(fd, Data([0x05, 0x00, 0x00, 0x01, 0, 0, 0, 0, 0, 0]))
    }

    static func writeFailure(_ fd: Int32) {
        try? SocketIO.writeAll(fd, Data([0x05, 0x01, 0x00, 0x01, 0, 0, 0, 0, 0, 0]))
    }

    private static func ipv6String(_ bytes: [UInt8]) -> String {
        stride(from: 0, to: 16, by: 2).map { index in
            String(format: "%x", UInt16(bytes[index]) << 8 | UInt16(bytes[index + 1]))
        }.joined(separator: ":")
    }
}
