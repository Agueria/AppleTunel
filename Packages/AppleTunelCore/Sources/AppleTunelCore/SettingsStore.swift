import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var automaticMethod: Bool
    public var method: DesyncMethod
    public var exclusions: [String]
    public var proxyPort: UInt16

    public init(
        automaticMethod: Bool = true,
        method: DesyncMethod = .split2,
        exclusions: [String] = DefaultExclusions.domains,
        proxyPort: UInt16 = 19_473
    ) {
        self.automaticMethod = automaticMethod
        self.method = method
        self.exclusions = exclusions
        self.proxyPort = proxyPort
    }
}

public enum SettingsStore {
    public static func load() -> AppSettings {
        guard
            let data = try? Data(contentsOf: AppPaths.settingsFile),
            let settings = try? JSONDecoder().decode(AppSettings.self, from: data)
        else {
            return AppSettings()
        }
        return settings
    }

    public static func save(_ settings: AppSettings) throws {
        try AppPaths.ensureSupportDirectory()
        let data = try JSONEncoder.pretty.encode(settings)
        try data.write(to: AppPaths.settingsFile, options: .atomic)
    }
}

extension JSONEncoder {
    public static var pretty: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}
