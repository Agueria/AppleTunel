import Testing
@testable import AppleTunelCore

@Suite("Launch environment")
struct LaunchEnvironmentTests {
    @Test("builds Dock-visible proxy variables for the local listener")
    func buildsProxyVariables() {
        let values = LaunchEnvironment.desired(host: "127.0.0.1", port: 19473)
        #expect(values["HTTP_PROXY"] == "http://127.0.0.1:19473")
        #expect(values["HTTPS_PROXY"] == "http://127.0.0.1:19473")
        #expect(values["ALL_PROXY"] == "socks5://127.0.0.1:19473")
        #expect(values["NO_PROXY"] == "localhost,127.0.0.1,::1")
    }

    @Test("restores previous values and unsets variables that were empty")
    func restoresPreviousValues() {
        let recorder = EnvRecorder()
        let environment = LaunchEnvironment(
            read: { key in recorder.current[key] ?? "" },
            write: { key, value in
                recorder.writes.append((key, value))
                recorder.current[key] = value
            },
            unset: { key in
                recorder.unsets.append(key)
                recorder.current[key] = nil
            }
        )
        let snapshot = LaunchEnvironmentSnapshot(values: [
            "HTTP_PROXY": "",
            "HTTPS_PROXY": "http://old:8080"
        ])
        environment.restore(snapshot)
        #expect(recorder.unsets.contains("HTTP_PROXY"))
        #expect(recorder.writes.contains { $0.0 == "HTTPS_PROXY" && $0.1 == "http://old:8080" })
    }
}

final class EnvRecorder: @unchecked Sendable {
    var current: [String: String] = [:]
    var writes: [(String, String)] = []
    var unsets: [String] = []
}
