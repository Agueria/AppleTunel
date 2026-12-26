import Testing
@testable import AppleTunelCore

@Suite("Per-network method memory")
struct MethodMemoryTests {
    @Test("returns the method saved for the current network")
    func returnsSavedMethod() {
        var memory = MethodMemory()
        memory.save(.split1, for: "en0|192.168.1.1")
        memory.save(.oobSNI, for: "en0|10.0.0.1")
        #expect(memory.method(for: "en0|192.168.1.1") == .split1)
        #expect(memory.method(for: "en0|10.0.0.1") == .oobSNI)
        #expect(memory.method(for: "en1|1.1.1.1") == nil)
    }
}
