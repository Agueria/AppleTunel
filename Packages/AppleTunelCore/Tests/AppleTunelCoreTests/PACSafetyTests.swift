import Testing
@testable import AppleTunelCore

@Suite("PAC safety")
struct PACSafetyTests {
    @Test("does not enable PAC when the proxy is not listening")
    func refusesPACWithoutProxy() {
        #expect(!PACSafety.canEnable(proxyListening: false))
        #expect(PACSafety.canEnable(proxyListening: true))
    }

    @Test("watchdog disables PAC when the proxy dies")
    func watchdogDisablesPACWhenProxyDies() {
        #expect(PACSafety.shouldDisable(pacEnabled: true, proxyListening: false))
        #expect(!PACSafety.shouldDisable(pacEnabled: true, proxyListening: true))
        #expect(!PACSafety.shouldDisable(pacEnabled: false, proxyListening: false))
    }
}
