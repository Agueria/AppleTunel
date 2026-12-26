import Foundation

public enum PrivilegedNetwork {
    public static func run(_ arguments: [String]) throws -> String {
        do {
            return try NetworkConfigurator.runNetworkSetup(arguments)
        } catch {
            return try runWithAdministratorPrivileges(arguments)
        }
    }

    public static func runWithAdministratorPrivileges(_ arguments: [String]) throws -> String {
        let command = (["/usr/sbin/networksetup"] + arguments)
            .map(shellEscape)
            .joined(separator: " ")
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escaped)\" with administrator privileges"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr
        try process.run()
        process.waitUntilExit()
        let output = String(decoding: stdout.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        if process.terminationStatus != 0 {
            let error = String(decoding: stderr.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            throw NetworkConfigurator.ConfigError.commandFailed(error.isEmpty ? output : error)
        }
        return output
    }

    private static func shellEscape(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
