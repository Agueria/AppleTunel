import Foundation

public struct MethodResult: Equatable, Sendable {
    public var discordTLS13: Bool
    public var discordTLS12: Bool

    public init(discordTLS13: Bool, discordTLS12: Bool) {
        self.discordTLS13 = discordTLS13
        self.discordTLS12 = discordTLS12
    }

    public var passed: Bool { discordTLS13 && discordTLS12 }
}

public enum MethodSelector {
    public static func choose(_ results: [DesyncMethod: MethodResult]) -> DesyncMethod? {
        DesyncMethod.automaticOrder.first { method in
            results[method]?.passed == true
        }
    }
}
