import Testing
@testable import AppleTunelCore

@Suite("curl HTTP/3 detection")
struct CurlFeatureTests {
    @Test("reads HTTP/3 from the Features line only")
    func readsFeaturesLine() {
        let withoutHTTP3 = """
        curl 8.7.1 (x86_64-apple-darwin26.0) libcurl/8.7.1
        Protocols: http https
        Features: alt-svc AsynchDNS HTTP2 HTTPS-proxy IPv6 SSL
        """
        let withHTTP3 = """
        curl 8.11.0
        Features: alt-svc HTTP2 HTTP3 HTTPS-proxy IPv6 SSL
        """
        #expect(!CurlFeatures.supportsHTTP3(versionOutput: withoutHTTP3))
        #expect(CurlFeatures.supportsHTTP3(versionOutput: withHTTP3))
    }

    @Test("does not treat --http3 help text as runtime support")
    func ignoresHelpFlags() {
        let helpLike = """
        curl 8.7.1
        Features: HTTP2 IPv6 SSL
             --http3
             --http3-only
        """
        #expect(!CurlFeatures.supportsHTTP3(versionOutput: helpLike))
    }
}
