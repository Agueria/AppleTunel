import Foundation
import Testing
@testable import AppleTunelCore

@Suite("HTTP CONNECT parser")
struct ConnectParserTests {
    @Test("reads host and port from the request line when Host has no port")
    func connectUsesRequestLinePort() throws {
        let raw = """
        CONNECT discord.com:443 HTTP/1.1\r
        Host: discord.com\r
        User-Agent: URLSession\r
        \r

        """
        let target = try ConnectParser.parse(Data(raw.utf8))
        #expect(target.host == "discord.com")
        #expect(target.port == 443)
    }

    @Test("keeps a non-default port from the request line")
    func connectKeepsExplicitPort() throws {
        let raw = "CONNECT updates.discord.com:8443 HTTP/1.1\r\nHost: updates.discord.com:8443\r\n\r\n"
        let target = try ConnectParser.parse(Data(raw.utf8))
        #expect(target.host == "updates.discord.com")
        #expect(target.port == 8443)
    }

    @Test("rejects a plain GET proxy request")
    func rejectsPlainHTTPProxy() {
        let raw = "GET http://example.com/ HTTP/1.1\r\nHost: example.com\r\n\r\n"
        #expect(throws: ConnectParser.ParseError.notConnect) {
            try ConnectParser.parse(Data(raw.utf8))
        }
    }
}
