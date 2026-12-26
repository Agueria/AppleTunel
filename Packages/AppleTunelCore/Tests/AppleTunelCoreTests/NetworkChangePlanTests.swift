import Testing
@testable import AppleTunelCore

@Suite("Network change plan")
struct NetworkChangePlanTests {
    @Test("does nothing while the tunnel is off")
    func idleWhenOff() {
        let plan = NetworkChangePlan.decide(
            pacEnabled: false,
            proxyRunning: false,
            fingerprintChanged: true,
            automatic: true,
            rememberedMethod: false
        )
        #expect(plan == .idle)
    }

    @Test("restarts the proxy and reapplies PAC after a network change")
    func restartsWhenNetworkChanges() {
        let plan = NetworkChangePlan.decide(
            pacEnabled: true,
            proxyRunning: true,
            fingerprintChanged: true,
            automatic: true,
            rememberedMethod: true
        )
        #expect(plan.restartProxy)
        #expect(plan.reapplyPAC)
        #expect(plan.useRememberedMethod)
        #expect(!plan.remeasure)
    }

    @Test("remeasures when the new network has no saved method")
    func remeasuresUnknownNetwork() {
        let plan = NetworkChangePlan.decide(
            pacEnabled: true,
            proxyRunning: true,
            fingerprintChanged: true,
            automatic: true,
            rememberedMethod: false
        )
        #expect(plan.restartProxy)
        #expect(plan.remeasure)
        #expect(!plan.useRememberedMethod)
    }

    @Test("restarts a dead proxy without waiting for a fingerprint change")
    func restartsDeadProxy() {
        let plan = NetworkChangePlan.decide(
            pacEnabled: true,
            proxyRunning: false,
            fingerprintChanged: false,
            automatic: false,
            rememberedMethod: false
        )
        #expect(plan.restartProxy)
        #expect(plan.reapplyPAC)
        #expect(!plan.remeasure)
    }
}
