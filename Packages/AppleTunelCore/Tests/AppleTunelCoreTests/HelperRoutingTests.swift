import Testing
@testable import AppleTunelCore

@Suite("Helper routing")
struct HelperRoutingTests {
    @Test("prefers the helper socket when it answers ping")
    func prefersHelper() {
        #expect(HelperRouting.choose(helperReachable: true) == .helper)
        #expect(HelperRouting.choose(helperReachable: false) == .administratorFallback)
    }
}
