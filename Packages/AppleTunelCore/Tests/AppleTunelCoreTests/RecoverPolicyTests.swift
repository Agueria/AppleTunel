import Testing
@testable import AppleTunelCore

@Suite("Recover policy")
struct RecoverPolicyTests {
    @Test("restores leftover PAC only when the current URL is ours")
    func restoresOnlyOurPAC() {
        #expect(
            RecoverPolicy.shouldRestoreLeftover(
                snapshotExists: true,
                proxyRunning: false,
                currentPACURL: "file:///tmp/proxy.pac",
                ourPACURL: "file:///tmp/proxy.pac"
            )
        )
        #expect(
            !RecoverPolicy.shouldRestoreLeftover(
                snapshotExists: true,
                proxyRunning: false,
                currentPACURL: "https://example.com/proxy.pac",
                ourPACURL: "file:///tmp/proxy.pac"
            )
        )
        #expect(
            !RecoverPolicy.shouldRestoreLeftover(
                snapshotExists: true,
                proxyRunning: true,
                currentPACURL: "file:///tmp/proxy.pac",
                ourPACURL: "file:///tmp/proxy.pac"
            )
        )
    }

    @Test("watchdog leaves PAC alone during an intentional proxy restart")
    func skipsWatchdogDuringRestart() {
        #expect(!PACSafety.shouldDisable(pacEnabled: true, proxyListening: false, restarting: true))
        #expect(PACSafety.shouldDisable(pacEnabled: true, proxyListening: false, restarting: false))
    }
}
