import Foundation
import Testing
@testable import AppleTunelCore

@Suite("PAC generation")
struct PACGeneratorTests {
    @Test("sends excluded domains and localhost directly")
    func exclusionsAndLocalhostAreDirect() {
        let pac = PACGenerator.make(
            proxyHost: "127.0.0.1",
            proxyPort: 19473,
            exclusions: ["sahibinden.com", "vercel.com"]
        )
        #expect(pac.contains("sahibinden.com"))
        #expect(pac.contains("vercel.com"))
        #expect(pac.contains("localhost"))
        #expect(pac.contains("DIRECT"))
        #expect(pac.contains("PROXY 127.0.0.1:19473"))
        #expect(pac.contains("SOCKS5 127.0.0.1:19473"))
    }

    @Test("does not fall back to DIRECT for proxied hosts")
    func proxiedHostsHaveNoDirectFallback() {
        let pac = PACGenerator.make(
            proxyHost: "127.0.0.1",
            proxyPort: 19473,
            exclusions: []
        )
        #expect(!pac.contains("PROXY 127.0.0.1:19473; DIRECT"))
        #expect(!pac.contains("SOCKS5 127.0.0.1:19473; DIRECT"))
    }
}
