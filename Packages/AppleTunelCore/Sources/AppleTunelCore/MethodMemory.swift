import Foundation

public struct MethodMemory: Equatable, Codable, Sendable {
    public var methods: [String: DesyncMethod]
    public var hosts: [String: DesyncMethod]

    public init(methods: [String: DesyncMethod] = [:], hosts: [String: DesyncMethod] = [:]) {
        self.methods = methods
        self.hosts = hosts
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        methods = try container.decodeIfPresent([String: DesyncMethod].self, forKey: .methods) ?? [:]
        hosts = try container.decodeIfPresent([String: DesyncMethod].self, forKey: .hosts) ?? [:]
    }

    public func method(for fingerprint: String) -> DesyncMethod? {
        methods[fingerprint]
    }

    public mutating func save(_ method: DesyncMethod, for fingerprint: String) {
        methods[fingerprint] = method
    }

    public func method(forHost host: String) -> DesyncMethod? {
        let value = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let exact = hosts[value] { return exact }
        return hosts.first { value.hasSuffix("." + $0.key) }?.value
    }

    public mutating func save(_ method: DesyncMethod, forHost host: String) {
        let value = host.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !value.isEmpty else { return }
        hosts[value] = method
    }

    public static func load() -> MethodMemory {
        guard
            let data = try? Data(contentsOf: AppPaths.methodMemoryFile),
            let memory = try? JSONDecoder().decode(MethodMemory.self, from: data)
        else {
            return MethodMemory()
        }
        return memory
    }

    public func persist() throws {
        try AppPaths.ensureSupportDirectory()
        try JSONEncoder.pretty.encode(self).write(to: AppPaths.methodMemoryFile, options: .atomic)
    }
}

public enum HostMethodPolicy {
    public static func order(
        rememberedHost: DesyncMethod?,
        networkMethod: DesyncMethod,
        automatic: Bool
    ) -> [DesyncMethod] {
        var ordered: [DesyncMethod] = []
        if let rememberedHost {
            ordered.append(rememberedHost)
        }
        if !ordered.contains(networkMethod) {
            ordered.append(networkMethod)
        }
        if automatic {
            for method in DesyncMethod.automaticOrder where !ordered.contains(method) {
                ordered.append(method)
            }
        }
        return ordered
    }
}
