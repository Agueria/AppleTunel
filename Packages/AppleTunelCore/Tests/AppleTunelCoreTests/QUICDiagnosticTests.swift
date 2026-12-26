import Testing
@testable import AppleTunelCore

@Suite("QUIC diagnostics")
struct QUICDiagnosticTests {
    @Test("reports unsupported when curl has no HTTP/3")
    func reportsUnsupported() {
        #expect(Diagnostics.classifyQUIC(curlSupportsHTTP3: false, directOK: false, proxiedOK: false) == "unsupported")
    }

    @Test("reports bypass when HTTP/3 works directly")
    func reportsDirectQUIC() {
        #expect(Diagnostics.classifyQUIC(curlSupportsHTTP3: true, directOK: true, proxiedOK: false) == "direct")
    }

    @Test("reports blocked when HTTP/3 fails directly")
    func reportsBlockedQUIC() {
        #expect(Diagnostics.classifyQUIC(curlSupportsHTTP3: true, directOK: false, proxiedOK: false) == "blocked")
    }
}
