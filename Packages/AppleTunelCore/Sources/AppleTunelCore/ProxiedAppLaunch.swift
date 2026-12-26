import Foundation

public struct ProxiedAppCandidate: Equatable, Sendable {
    public var name: String
    public var path: String

    public init(name: String, path: String) {
        self.name = name
        self.path = path
    }
}

public enum ProxiedAppLaunch {
    public static let knownAppNames = ["Discord", "Roblox"]

    public static func environment(host: String, port: UInt16) -> [String: String] {
        LaunchEnvironment.desired(host: host, port: port)
    }

    public static func installedCandidates(
        applicationsDirectory: String = "/Applications",
        exists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> [ProxiedAppCandidate] {
        knownAppNames.compactMap { name in
            let path = (applicationsDirectory as NSString).appendingPathComponent("\(name).app")
            guard exists(path) else { return nil }
            return ProxiedAppCandidate(name: name, path: path)
        }
    }
}
