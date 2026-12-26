import Foundation
import Testing
@testable import AppleTunelCore

@Suite("HTTP proxy parser")
struct HTTPProxyParserTests {
    @Test("reads host from an absolute GET URL")
    func parsesAbsoluteGET() throws {
        let raw = "GET http://example.com/index.html HTTP/1.1\r\nHost: example.com\r\n\r\n"
        let target = try HTTPProxyParser.parse(Data(raw.utf8))
        #expect(target.host == "example.com")
        #expect(target.port == 80)
    }

    @Test("defaults HTTPS CONNECT to 443 when the request line has no port")
    func connectWithoutPortDefaultsTo443() throws {
        let raw = "CONNECT discord.com HTTP/1.1\r\nHost: discord.com\r\n\r\n"
        let target = try HTTPProxyParser.parse(Data(raw.utf8))
        #expect(target.host == "discord.com")
        #expect(target.port == 443)
    }
}
