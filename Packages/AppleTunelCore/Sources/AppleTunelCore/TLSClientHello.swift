import Foundation

public struct ParsedClientHello: Equatable, Sendable {
    public var serverName: String
    public var sniHostOffset: Int
    public var sniHostLength: Int
}

public enum TLSClientHello {
    public enum ParseError: Error, Equatable {
        case truncated
        case notHandshake
        case notClientHello
        case missingSNI
    }

    public static func parse(_ data: Data) throws -> ParsedClientHello {
        guard data.count >= 5 else { throw ParseError.truncated }
        guard data[0] == 0x16 else { throw ParseError.notHandshake }
        let recordLength = Int(data[3]) << 8 | Int(data[4])
        guard data.count >= 5 + recordLength else { throw ParseError.truncated }
        guard data.count >= 9, data[5] == 0x01 else { throw ParseError.notClientHello }

        var offset = 9
        guard data.count >= offset + 2 + 32 + 1 else { throw ParseError.truncated }
        offset += 2 + 32
        let sessionLength = Int(data[offset])
        offset += 1 + sessionLength
        guard data.count >= offset + 2 else { throw ParseError.truncated }
        let cipherLength = Int(data[offset]) << 8 | Int(data[offset + 1])
        offset += 2 + cipherLength
        guard data.count >= offset + 1 else { throw ParseError.truncated }
        let compressionLength = Int(data[offset])
        offset += 1 + compressionLength
        guard data.count >= offset + 2 else { throw ParseError.missingSNI }
        let extensionsLength = Int(data[offset]) << 8 | Int(data[offset + 1])
        offset += 2
        let extensionsEnd = offset + extensionsLength
        guard data.count >= extensionsEnd else { throw ParseError.truncated }

        while offset + 4 <= extensionsEnd {
            let type = Int(data[offset]) << 8 | Int(data[offset + 1])
            let length = Int(data[offset + 2]) << 8 | Int(data[offset + 3])
            offset += 4
            guard offset + length <= extensionsEnd else { throw ParseError.truncated }
            if type == 0 {
                return try parseSNI(data, start: offset, length: length)
            }
            offset += length
        }
        throw ParseError.missingSNI
    }

    private static func parseSNI(_ data: Data, start: Int, length: Int) throws -> ParsedClientHello {
        guard length >= 5 else { throw ParseError.missingSNI }
        var offset = start + 2
        let nameType = data[offset]
        offset += 1
        guard nameType == 0 else { throw ParseError.missingSNI }
        let nameLength = Int(data[offset]) << 8 | Int(data[offset + 1])
        offset += 2
        guard nameLength > 0, offset + nameLength <= start + length else {
            throw ParseError.missingSNI
        }
        let host = String(decoding: data[offset..<(offset + nameLength)], as: UTF8.self)
        return ParsedClientHello(serverName: host, sniHostOffset: offset, sniHostLength: nameLength)
    }
}
