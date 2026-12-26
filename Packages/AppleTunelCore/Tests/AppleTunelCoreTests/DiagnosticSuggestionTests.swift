import Testing
@testable import AppleTunelCore

@Suite("Diagnostic exclusion suggestions")
struct DiagnosticSuggestionTests {
    @Test("suggests exclusion when the proxy breaks a site that works directly")
    func suggestsWhenProxyBreaksWorkingSite() {
        let verdict = Diagnostics.classifyTLSFailure(
            directOK: true,
            proxiedOK: false,
            dns: .ok
        )
        #expect(verdict == "proxy")
        let hosts = Diagnostics.exclusionSuggestions(from: [
            DiagnosticFinding(host: "example.com", verdict: verdict)
        ])
        #expect(hosts == ["example.com"])
    }

    @Test("suggests exclusion for method and DNS failures")
    func suggestsMethodAndDNS() {
        let hosts = Diagnostics.exclusionSuggestions(from: [
            DiagnosticFinding(host: "Example.COM", verdict: "method"),
            DiagnosticFinding(host: "blocked.test", verdict: "dns"),
            DiagnosticFinding(host: "ok.test", verdict: "ok"),
            DiagnosticFinding(host: "dpi.test", verdict: "dpi")
        ])
        #expect(hosts == ["example.com", "blocked.test"])
    }

    @Test("parses findings from a diagnostic report")
    func parsesReportLines() {
        let report = DiagnosticReport(lines: [
            "example.com TLS dns4=ok dns6=unresolved dns=ok direct=true proxy=false verdict=proxy method=split2",
            "proxyListening=true port=19473"
        ])
        let findings = Diagnostics.findings(from: report)
        #expect(findings == [DiagnosticFinding(host: "example.com", verdict: "proxy")])
    }
}
