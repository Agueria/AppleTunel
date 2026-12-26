import Foundation

public struct MethodMemory: Equatable, Codable, Sendable {
    public var methods: [String: DesyncMethod]

    public init(methods: [String: DesyncMethod] = [:]) {
        self.methods = methods
    }

    public func method(for fingerprint: String) -> DesyncMethod? {
        methods[fingerprint]
    }

    public mutating func save(_ method: DesyncMethod, for fingerprint: String) {
        methods[fingerprint] = method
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
