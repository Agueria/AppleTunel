import Foundation
import Testing
@testable import AppleTunelCore

@Suite("SOCKS5 parser")
struct SOCKS5ParserTests {
    @Test("reads a domain CONNECT target and port 443")
    func parsesDomainConnect() throws {
        var request = Data([0x05, 0x01, 0x00, 0x03, 0x0b])
        request.append(Data("discord.com".utf8))
        request.append(contentsOf: [0x01, 0xbb])
        let target = try SOCKS5.parseConnectRequest(request)
        #expect(target.host == "discord.com")
        #expect(target.port == 443)
    }

    @Test("reads an IPv4 CONNECT target")
    func parsesIPv4Connect() throws {
        let request = Data([0x05, 0x01, 0x00, 0x01, 162, 159, 136, 232, 0x01, 0xbb])
        let target = try SOCKS5.parseConnectRequest(request)
        #expect(target.host == "162.159.136.232")
        #expect(target.port == 443)
    }

    @Test("rejects a truncated request")
    func rejectsTruncatedRequest() {
        #expect(throws: SOCKS5.ParseError.truncated) {
            try SOCKS5.parseConnectRequest(Data([0x05, 0x01, 0x00]))
        }
    }
}
