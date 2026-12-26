import Foundation

public enum DesyncMethod: String, CaseIterable, Codable, Sendable {
    case split2
    case split1
    case splitDisorder
    case disorderSNI
    case oobSNI

    public static let automaticOrder: [DesyncMethod] = [
        .split2, .split1, .splitDisorder, .disorderSNI, .oobSNI
    ]

    public var titleTR: String {
        switch self {
        case .split2: return "Split 2"
        case .split1: return "Split 1"
        case .splitDisorder: return "Split + Disorder"
        case .disorderSNI: return "Disorder SNI"
        case .oobSNI: return "OOB SNI"
        }
    }
}

public struct DesyncOutput: Equatable, Sendable {
    public var payload: Data
    public var tcpFragments: [Data]
    public var disorder: Bool
    public var oob: Bool
}

public enum DesyncEngine {
    public enum EngineError: Error, Equatable {
        case splitOutOfRange
    }

    public static func apply(_ hello: Data, method: DesyncMethod) throws -> DesyncOutput {
        let parsed = try TLSClientHello.parse(hello)
        switch method {
        case .split2:
            let payload = try splitTLSRecord(hello, atHandshakeOffset: parsed.sniHostOffset + 1)
            return DesyncOutput(
                payload: payload,
                tcpFragments: splitTCP(payload, at: 2),
                disorder: false,
                oob: false
            )
        case .split1:
            let payload = try splitTLSRecord(hello, atHandshakeOffset: parsed.sniHostOffset + 1)
            return DesyncOutput(
                payload: payload,
                tcpFragments: splitTCP(payload, at: 1),
                disorder: false,
                oob: false
            )
        case .splitDisorder:
            let payload = try splitTLSRecord(hello, atHandshakeOffset: parsed.sniHostOffset + 1)
            return DesyncOutput(
                payload: payload,
                tcpFragments: splitTCP(payload, at: max(parsed.sniHostOffset, 1)),
                disorder: true,
                oob: false
            )
        case .disorderSNI:
            let payload = try splitTLSRecord(hello, atHandshakeOffset: parsed.sniHostOffset + 1)
            return DesyncOutput(
                payload: payload,
                tcpFragments: splitTCP(payload, at: parsed.sniHostOffset + 1),
                disorder: true,
                oob: false
            )
        case .oobSNI:
            return DesyncOutput(
                payload: hello,
                tcpFragments: splitTCP(hello, at: parsed.sniHostOffset + 1),
                disorder: false,
                oob: true
            )
        }
    }

    public static func splitTLSRecord(_ record: Data, atHandshakeOffset absoluteOffset: Int) throws -> Data {
        guard record.count >= 5, record[0] == 0x16 else { throw EngineError.splitOutOfRange }
        let recordLength = Int(record[3]) << 8 | Int(record[4])
        guard record.count >= 5 + recordLength else { throw EngineError.splitOutOfRange }
        guard absoluteOffset > 5, absoluteOffset < 5 + recordLength else {
            throw EngineError.splitOutOfRange
        }

        let firstPayload = record[5..<absoluteOffset]
        let secondPayload = record[absoluteOffset..<(5 + recordLength)]
        var output = Data()
        output.append(contentsOf: [0x16, record[1], record[2]])
        output.append(UInt8((firstPayload.count >> 8) & 0xff))
        output.append(UInt8(firstPayload.count & 0xff))
        output.append(firstPayload)
        output.append(contentsOf: [0x16, record[1], record[2]])
        output.append(UInt8((secondPayload.count >> 8) & 0xff))
        output.append(UInt8(secondPayload.count & 0xff))
        output.append(secondPayload)
        if record.count > 5 + recordLength {
            output.append(record[(5 + recordLength)...])
        }
        return output
    }

    public static func splitTCP(_ data: Data, at offset: Int) -> [Data] {
        let clamped = min(max(offset, 1), max(data.count - 1, 1))
        guard data.count > 1 else { return [data] }
        return [Data(data.prefix(clamped)), Data(data.suffix(data.count - clamped))]
    }
}
