import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Transparent proxy flow policy")
struct FlowPolicyTests {
    @Test("intercepts outbound HTTPS except exclusions and localhost")
    func interceptsHTTPS() {
        let exclusions = DomainList(["sahibinden.com"])
        #expect(FlowPolicy.shouldIntercept(host: "example.com", port: 443, exclusions: exclusions))
        #expect(!FlowPolicy.shouldIntercept(host: "sahibinden.com", port: 443, exclusions: exclusions))
        #expect(!FlowPolicy.shouldIntercept(host: "www.sahibinden.com", port: 443, exclusions: exclusions))
        #expect(!FlowPolicy.shouldIntercept(host: "localhost", port: 443, exclusions: exclusions))
        #expect(!FlowPolicy.shouldIntercept(host: "127.0.0.1", port: 443, exclusions: exclusions))
        #expect(!FlowPolicy.shouldIntercept(host: "example.com", port: 53, exclusions: exclusions))
    }

    @Test("treats a TLS alert or empty reply as a failed handshake")
    func detectsFailedHandshake() {
        #expect(!HandshakeProbe.looksSuccessful(Data()))
        #expect(!HandshakeProbe.looksSuccessful(Data([0x15, 0x03, 0x03])))
        #expect(HandshakeProbe.looksSuccessful(Data([0x16, 0x03, 0x03])))
        #expect(HandshakeProbe.looksSuccessful(Data([0x14, 0x03, 0x03])))
    }
}
