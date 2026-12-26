import Testing
@testable import AppleTunelCore

@Suite("Proxied app launch environment")
struct AppLaunchEnvironmentTests {
    @Test("builds HTTP and SOCKS proxy variables for a child app")
    func buildsEnvironment() {
        let env = ProxiedAppLaunch.environment(host: "127.0.0.1", port: 19_473)
        #expect(env["HTTP_PROXY"] == "http://127.0.0.1:19473")
        #expect(env["HTTPS_PROXY"] == "http://127.0.0.1:19473")
        #expect(env["ALL_PROXY"] == "socks5://127.0.0.1:19473")
        #expect(env["NO_PROXY"] == "localhost,127.0.0.1,::1")
        #expect(env["http_proxy"] == env["HTTP_PROXY"])
    }

    @Test("finds known Dock apps that ignore the system proxy")
    func findsKnownApps() {
        let found = ProxiedAppLaunch.installedCandidates(
            applicationsDirectory: "/Applications",
            exists: { path in
                path.hasSuffix("/Discord.app") || path.hasSuffix("/Roblox.app")
            }
        )
        #expect(found.map(\.name) == ["Discord", "Roblox"])
        #expect(found[0].path == "/Applications/Discord.app")
    }
}
