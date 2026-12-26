import Testing
@testable import AppleTunelCore

@Suite("Diagnostic classification")
struct DiagnosticClassifyTests {
    @Test("labels DNS poison when direct fails and proxy succeeds")
    func labelsDNSPoison() {
        let verdict = Diagnostics.classifyTLSFailure(
            directOK: false,
            proxiedOK: true,
            dns: .poisoned
        )
        #expect(verdict == "dns")
    }

    @Test("labels DPI when DNS is clean and only proxy works")
    func labelsDPI() {
        let verdict = Diagnostics.classifyTLSFailure(
            directOK: false,
            proxiedOK: true,
            dns: .ok
        )
        #expect(verdict == "dpi")
    }
}
