import Foundation

public enum NetworkServiceList {
    public static func parse(_ output: String) -> [String] {
        output
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { line in
                !line.isEmpty
                    && !line.hasPrefix("An asterisk")
                    && !line.hasPrefix("*")
            }
    }
}

public enum NetworkFingerprint {
    public static func parse(routeOutput: String, ssid: String?) -> String {
        var gateway = ""
        var iface = ""
        for line in routeOutput.split(whereSeparator: \.isNewline) {
            let text = line.trimmingCharacters(in: .whitespaces)
            if text.hasPrefix("gateway:") {
                gateway = text.dropFirst("gateway:".count).trimmingCharacters(in: .whitespaces)
            } else if text.hasPrefix("interface:") {
                iface = text.dropFirst("interface:".count).trimmingCharacters(in: .whitespaces)
            }
        }
        let base = "\(iface)|\(gateway)"
        if let ssid, !ssid.isEmpty {
            return "\(base)|\(ssid)"
        }
        return base
    }

    public static func current() -> String {
        let route = (try? run("/sbin/route", ["-n", "get", "default"])) ?? ""
        let ssid = currentSSID()
        return parse(routeOutput: route, ssid: ssid)
    }

    private static func currentSSID() -> String? {
        let output = (try? run("/usr/sbin/networksetup", ["-getairportnetwork", "Wi-Fi"])) ?? ""
        let prefix = "Current Wi-Fi Network: "
        guard output.contains(prefix) else { return nil }
        return output.replacingOccurrences(of: prefix, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func run(_ path: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        return String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    }
}
