import Testing
@testable import AppleTunelCore

@Suite("Network configurator safety")
struct NetworkConfiguratorTests {
    @Test("does not call networksetup when the proxy is down")
    func refusesEnableWhenProxyDown() {
        let recorder = CommandRecorder()
        let configurator = NetworkConfigurator { arguments in
            recorder.commands.append(arguments)
            return ""
        }
        #expect(throws: NetworkConfigurator.ConfigError.proxyNotListening) {
            try configurator.enablePAC(
                service: "Wi-Fi",
                pacURL: "file:///tmp/proxy.pac",
                proxyListening: false
            )
        }
        #expect(recorder.commands.isEmpty)
    }

    @Test("refuses restore when snapshot is missing")
    func refusesBlindRestore() {
        let recorder = CommandRecorder()
        let configurator = NetworkConfigurator { arguments in
            recorder.commands.append(arguments)
            return ""
        }
        #expect(throws: NetworkConfigurator.ConfigError.missingSnapshot) {
            try configurator.restore(Optional<NetworkSnapshot>.none)
        }
        #expect(recorder.commands.isEmpty)
    }
}

final class CommandRecorder: @unchecked Sendable {
    var commands: [[String]] = []
}
