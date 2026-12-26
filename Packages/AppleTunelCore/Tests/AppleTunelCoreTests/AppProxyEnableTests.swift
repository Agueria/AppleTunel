import Testing
@testable import AppleTunelCore

@Suite("App proxy enable")
struct AppProxyEnableTests {
    @Test("enables PAC, HTTP, HTTPS, and SOCKS together")
    func enablesAllProxyKinds() throws {
        let recorder = CommandRecorder()
        let configurator = NetworkConfigurator { arguments in
            recorder.commands.append(arguments)
            if arguments.first == "-listallnetworkservices" {
                return """
                An asterisk (*) denotes that a network service is disabled.
                Wi-Fi
                """
            }
            return ""
        }

        try configurator.enableAppProxiesOnAllServices(
            pacURL: "file:///tmp/proxy.pac",
            host: "127.0.0.1",
            port: 19473,
            proxyListening: true
        )

        let flat = recorder.commands.map { $0.joined(separator: " ") }
        #expect(flat.contains("-setautoproxyurl Wi-Fi file:///tmp/proxy.pac"))
        #expect(flat.contains("-setautoproxystate Wi-Fi on"))
        #expect(flat.contains("-setwebproxy Wi-Fi 127.0.0.1 19473"))
        #expect(flat.contains("-setwebproxystate Wi-Fi on"))
        #expect(flat.contains("-setsecurewebproxy Wi-Fi 127.0.0.1 19473"))
        #expect(flat.contains("-setsecurewebproxystate Wi-Fi on"))
        #expect(flat.contains("-setsocksfirewallproxy Wi-Fi 127.0.0.1 19473"))
        #expect(flat.contains("-setsocksfirewallproxystate Wi-Fi on"))
    }

    @Test("does not write proxies when the local listener is down")
    func refusesWhenProxyDown() {
        let recorder = CommandRecorder()
        let configurator = NetworkConfigurator { arguments in
            recorder.commands.append(arguments)
            return ""
        }
        #expect(throws: NetworkConfigurator.ConfigError.proxyNotListening) {
            try configurator.enableAppProxies(
                service: "Wi-Fi",
                pacURL: "file:///tmp/proxy.pac",
                host: "127.0.0.1",
                port: 19473,
                proxyListening: false
            )
        }
        #expect(recorder.commands.isEmpty)
    }
}
