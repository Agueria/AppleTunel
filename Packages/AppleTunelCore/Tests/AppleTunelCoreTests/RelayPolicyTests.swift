import Testing
@testable import AppleTunelCore

@Suite("Relay policy")
struct RelayPolicyTests {
    @Test("skips desync for excluded hosts")
    func skipsExcludedHosts() {
        let exclusions = DomainList(["sahibinden.com"])
        #expect(!RelayPolicy.shouldDesync(host: "sahibinden.com", exclusions: exclusions))
        #expect(!RelayPolicy.shouldDesync(host: "www.sahibinden.com", exclusions: exclusions))
        #expect(RelayPolicy.shouldDesync(host: "example.com", exclusions: exclusions))
    }
}
