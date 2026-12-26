import Testing
@testable import AppleTunelCore

@Suite("Automatic method selection")
struct MethodSelectorTests {
    @Test("picks the first method that passed TLS 1.2 and 1.3")
    func picksFirstSuccessfulMethod() {
        let selected = MethodSelector.choose([
            .split2: MethodResult(discordTLS13: false, discordTLS12: false),
            .split1: MethodResult(discordTLS13: true, discordTLS12: true),
            .splitDisorder: MethodResult(discordTLS13: true, discordTLS12: true)
        ])
        #expect(selected == .split1)
    }

    @Test("requires both TLS versions to pass")
    func requiresBothTLSVersions() {
        let selected = MethodSelector.choose([
            .split2: MethodResult(discordTLS13: true, discordTLS12: false)
        ])
        #expect(selected == nil)
    }
}
