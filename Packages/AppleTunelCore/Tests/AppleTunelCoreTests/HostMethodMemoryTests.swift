import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Per-host method memory")
struct HostMethodMemoryTests {
    @Test("returns the method saved for a host and its subdomains")
    func returnsHostMethod() {
        var memory = MethodMemory()
        memory.save(.oobSNI, forHost: "example.com")
        #expect(memory.method(forHost: "example.com") == .oobSNI)
        #expect(memory.method(forHost: "cdn.example.com") == .oobSNI)
        #expect(memory.method(forHost: "other.test") == nil)
    }

    @Test("prefers the remembered host method, then the network method")
    func ordersMethods() {
        let order = HostMethodPolicy.order(
            rememberedHost: .oobSNI,
            networkMethod: .split2,
            automatic: true
        )
        #expect(order.first == .oobSNI)
        #expect(order.contains(.split2))
        #expect(Set(order).count == order.count)
    }

    @Test("keeps a manual method unless a host override exists")
    func manualUsesSingleMethod() {
        let order = HostMethodPolicy.order(
            rememberedHost: nil,
            networkMethod: .split1,
            automatic: false
        )
        #expect(order == [.split1])
    }

    @Test("decodes old method-memory files that have no host map")
    func decodesLegacyMemory() throws {
        let json = """
        {"methods":{"en0|1.1.1.1":"split1"}}
        """
        let memory = try JSONDecoder().decode(MethodMemory.self, from: Data(json.utf8))
        #expect(memory.method(for: "en0|1.1.1.1") == .split1)
        #expect(memory.method(forHost: "example.com") == nil)
    }
}
