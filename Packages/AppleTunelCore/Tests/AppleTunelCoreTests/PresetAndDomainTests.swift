import Testing
@testable import AppleTunelCore

@Suite("Presets and domains")
struct PresetAndDomainTests {
    @Test("automatic order starts with Split 2")
    func automaticOrderStartsWithSplit2() {
        #expect(DesyncMethod.automaticOrder.first == .split2)
        #expect(DesyncMethod.automaticOrder.contains(.split1))
        #expect(DesyncMethod.automaticOrder.contains(.oobSNI))
    }

    @Test("matches a domain and its subdomains")
    func matchesSubdomains() {
        let list = DomainList(["sahibinden.com", "vercel.com"])
        #expect(list.contains("sahibinden.com"))
        #expect(list.contains("www.sahibinden.com"))
        #expect(!list.contains("example.com"))
    }
}
