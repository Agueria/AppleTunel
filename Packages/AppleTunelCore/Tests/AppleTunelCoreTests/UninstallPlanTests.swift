import Testing
@testable import AppleTunelCore

@Suite("Uninstall plan")
struct UninstallPlanTests {
    @Test("restores snapshots before deleting support files")
    func restoresBeforeDelete() {
        let steps = UninstallPlan.steps(hasSnapshot: true)
        #expect(steps.first == .restoreNetwork)
        #expect(steps.contains(.removeSupportDirectory))
        #expect(steps.last == .removeSupportDirectory)
    }

    @Test("does not invent a restore when no snapshot exists")
    func skipsBlindRestore() {
        let steps = UninstallPlan.steps(hasSnapshot: false)
        #expect(!steps.contains(.restoreNetwork))
        #expect(steps.contains(.disableAutoProxy))
    }
}
