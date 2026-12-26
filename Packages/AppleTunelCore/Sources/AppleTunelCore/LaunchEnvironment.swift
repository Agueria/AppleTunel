import Foundation

public struct LaunchEnvironmentSnapshot: Equatable, Codable, Sendable {
    public var values: [String: String]

    public init(values: [String: String]) {
        self.values = values
    }
}

public struct LaunchEnvironment: Sendable {
    public static let keys = [
        "HTTP_PROXY", "HTTPS_PROXY", "ALL_PROXY", "NO_PROXY",
        "http_proxy", "https_proxy", "all_proxy", "no_proxy"
    ]

    public var read: @Sendable (String) -> String
    public var write: @Sendable (String, String) -> Void
    public var unset: @Sendable (String) -> Void

    public init(
        read: @escaping @Sendable (String) -> String = LaunchEnvironment.readLaunchctl,
        write: @escaping @Sendable (String, String) -> Void = LaunchEnvironment.writeLaunchctl,
        unset: @escaping @Sendable (String) -> Void = LaunchEnvironment.unsetLaunchctl
    ) {
        self.read = read
        self.write = write
        self.unset = unset
    }

    public static func desired(host: String, port: UInt16) -> [String: String] {
        let http = "http://\(host):\(port)"
        let socks = "socks5://\(host):\(port)"
        let bypass = "localhost,127.0.0.1,::1"
        return [
            "HTTP_PROXY": http,
            "HTTPS_PROXY": http,
            "ALL_PROXY": socks,
            "NO_PROXY": bypass,
            "http_proxy": http,
            "https_proxy": http,
            "all_proxy": socks,
            "no_proxy": bypass
        ]
    }

    public func snapshot() -> LaunchEnvironmentSnapshot {
        var values: [String: String] = [:]
        for key in Self.keys {
            values[key] = read(key)
        }
        return LaunchEnvironmentSnapshot(values: values)
    }

    public func apply(host: String, port: UInt16) {
        for (key, value) in Self.desired(host: host, port: port) {
            write(key, value)
        }
    }

    public func restore(_ snapshot: LaunchEnvironmentSnapshot) {
        for key in Self.keys {
            let previous = snapshot.values[key] ?? ""
            if previous.isEmpty {
                unset(key)
            } else {
                write(key, previous)
            }
        }
    }

    public static func readLaunchctl(_ key: String) -> String {
        run(["getenv", key]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func writeLaunchctl(_ key: String, _ value: String) {
        _ = run(["setenv", key, value])
    }

    public static func unsetLaunchctl(_ key: String) {
        _ = run(["unsetenv", key])
    }

    private static func run(_ arguments: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            return String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        } catch {
            return ""
        }
    }
}
