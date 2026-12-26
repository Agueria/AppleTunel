import Foundation

public struct NetworkChangePlan: Equatable, Sendable {
    public var restartProxy: Bool
    public var reapplyPAC: Bool
    public var useRememberedMethod: Bool
    public var remeasure: Bool

    public static let idle = NetworkChangePlan(
        restartProxy: false,
        reapplyPAC: false,
        useRememberedMethod: false,
        remeasure: false
    )

    public static func decide(
        pacEnabled: Bool,
        proxyRunning: Bool,
        fingerprintChanged: Bool,
        automatic: Bool,
        rememberedMethod: Bool
    ) -> NetworkChangePlan {
        guard pacEnabled else { return .idle }
        let needsRestart = !proxyRunning || fingerprintChanged
        guard needsRestart else { return .idle }
        return NetworkChangePlan(
            restartProxy: true,
            reapplyPAC: true,
            useRememberedMethod: automatic && rememberedMethod,
            remeasure: automatic && fingerprintChanged && !rememberedMethod
        )
    }
}
