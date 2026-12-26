import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Desync")
struct DesyncTests {
    @Test("Split 2 inserts a TLS record header and splits TCP after two bytes")
    func split2RecordAndTCPSplit() throws {
        let hello = try ClientHelloFixture.discord()
        let parsed = try TLSClientHello.parse(hello)
        let output = try DesyncEngine.apply(hello, method: .split2)
        #expect(output.payload.count == hello.count + 5)
        #expect(output.tcpFragments.count == 2)
        #expect(output.tcpFragments[0].count == 2)
        #expect(output.tcpFragments[1].count == output.payload.count - 2)

        let splitAt = parsed.sniHostOffset + 1
        #expect(output.payload[0] == 0x16)
        let firstLen = Int(output.payload[3]) << 8 | Int(output.payload[4])
        #expect(firstLen == splitAt - 5)
        #expect(output.payload[splitAt] == 0x16)
    }

    @Test("record split keeps the original handshake bytes in order")
    func recordSplitPreservesHandshakeBytes() throws {
        let hello = try ClientHelloFixture.discord()
        let parsed = try TLSClientHello.parse(hello)
        let split = try DesyncEngine.splitTLSRecord(hello, atHandshakeOffset: parsed.sniHostOffset + 1)
        var reconstructed = Data()
        reconstructed.append(split[5..<Int(5 + (Int(split[3]) << 8 | Int(split[4])))])
        let secondHeader = 5 + (Int(split[3]) << 8 | Int(split[4]))
        let secondLen = Int(split[secondHeader + 3]) << 8 | Int(split[secondHeader + 4])
        reconstructed.append(split[(secondHeader + 5)..<(secondHeader + 5 + secondLen)])
        #expect(reconstructed == hello[5...])
    }
}
