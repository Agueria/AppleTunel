import Testing
@testable import AppleTunelCore

@Suite("networksetup parsers")
struct NetworkSetupParserTests {
    @Test("parses a disabled auto proxy")
    func parsesDisabledAutoProxy() {
        let parsed = NetworkSetupParser.autoProxy("""
        URL: (null)
        Enabled: No
        """)
        #expect(parsed.enabled == false)
        #expect(parsed.url.isEmpty)
    }

    @Test("parses an enabled HTTPS proxy")
    func parsesHTTPSProxy() {
        let parsed = NetworkSetupParser.proxy("""
        Enabled: Yes
        Server: 127.0.0.1
        Port: 19473
        Authenticated Proxy Enabled: 0
        """)
        #expect(parsed.enabled)
        #expect(parsed.host == "127.0.0.1")
        #expect(parsed.port == 19473)
    }

    @Test("treats empty DNS output as no servers")
    func parsesEmptyDNS() {
        let servers = NetworkSetupParser.dnsServers("There aren't any DNS Servers set on Wi-Fi.")
        #expect(servers.isEmpty)
    }
}
