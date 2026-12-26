import Foundation
import Testing
@testable import AppleTunelCore

@Suite("Settings persistence")
struct SettingsStoreTests {
    @Test("loads old settings files without a login-item flag")
    func decodesLegacySettings() throws {
        let json = """
        {"automaticMethod":true,"method":"split2","exclusions":["sahibinden.com"],"proxyPort":19473}
        """
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))
        #expect(settings.launchAtLogin == false)
        #expect(settings.proxyPort == 19_473)
        #expect(settings.exclusions == ["sahibinden.com"])
    }

    @Test("round-trips the launch-at-login choice")
    func roundTripsLaunchAtLogin() throws {
        var settings = AppSettings()
        settings.launchAtLogin = true
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)
        #expect(decoded.launchAtLogin)
    }
}
