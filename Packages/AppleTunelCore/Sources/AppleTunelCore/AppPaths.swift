import Foundation

public enum AppPaths {
    public static var supportDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("AppleTunel", isDirectory: true)
    }

    public static var pacFile: URL {
        supportDirectory.appendingPathComponent("proxy.pac")
    }

    public static var snapshotFile: URL {
        supportDirectory.appendingPathComponent("network-snapshot.json")
    }

    public static var settingsFile: URL {
        supportDirectory.appendingPathComponent("settings.json")
    }

    public static var methodFile: URL {
        supportDirectory.appendingPathComponent("selected-method.json")
    }

    public static var methodMemoryFile: URL {
        supportDirectory.appendingPathComponent("method-memory.json")
    }

    public static var helperSocket: URL {
        URL(fileURLWithPath: "/var/run/appletunel-helper.sock")
    }

    public static var dohCacheFile: URL {
        supportDirectory.appendingPathComponent("doh-server.txt")
    }

    public static var launchEnvironmentFile: URL {
        supportDirectory.appendingPathComponent("launch-environment.json")
    }

    public static func ensureSupportDirectory() throws {
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
    }
}
