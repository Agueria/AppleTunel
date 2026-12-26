import Testing
@testable import AppleTunelCore

@Suite("Diagnostic IPv6 DNS")
struct DiagnosticIPv6Tests {
    @Test("keeps IPv4 and IPv6 poison results separate")
    func separatesFamilies() {
        let report = DNSPoison.familyReport(
            systemIPv4: ["195.175.254.2"],
            dohIPv4: ["162.159.136.232"],
            systemIPv6: ["2606:4700:4700::1111"],
            dohIPv6: ["2606:4700:4700::1111"]
        )
        #expect(report.ipv4 == .poisoned)
        #expect(report.ipv6 == .ok)
        #expect(report.combined == .poisoned)
    }

    @Test("marks IPv6 poison when AAAA answers disagree")
    func flagsIPv6Mismatch() {
        let report = DNSPoison.familyReport(
            systemIPv4: ["1.1.1.1"],
            dohIPv4: ["1.1.1.1"],
            systemIPv6: ["2001:db8::1"],
            dohIPv6: ["2606:4700::1111"]
        )
        #expect(report.ipv4 == .ok)
        #expect(report.ipv6 == .poisoned)
        #expect(report.combined == .poisoned)
    }

    @Test("treats missing AAAA as unresolved instead of poisoned")
    func unresolvedWhenNoAAAA() {
        let report = DNSPoison.familyReport(
            systemIPv4: ["1.1.1.1"],
            dohIPv4: ["1.1.1.1"],
            systemIPv6: [],
            dohIPv6: []
        )
        #expect(report.ipv6 == .unresolved)
        #expect(report.combined == .ok)
    }

    @Test("classifies TLS using the combined family poison result")
    func classifyUsesCombinedPoison() {
        let verdict = Diagnostics.classifyTLSFailure(
            directOK: false,
            proxiedOK: true,
            dns: .poisoned
        )
        #expect(verdict == "dns")
    }
}
