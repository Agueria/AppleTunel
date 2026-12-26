import Foundation

public enum UninstallStep: String, Equatable, Sendable {
    case restoreNetwork
    case disableAutoProxy
    case removeSupportDirectory
}

public enum UninstallPlan {
    public static func steps(hasSnapshot: Bool) -> [UninstallStep] {
        if hasSnapshot {
            return [.restoreNetwork, .removeSupportDirectory]
        }
        return [.disableAutoProxy, .removeSupportDirectory]
    }
}

public enum HelperRoute: Equatable, Sendable {
    case helper
    case administratorFallback
}

public enum HelperRouting {
    public static func choose(helperReachable: Bool) -> HelperRoute {
        helperReachable ? .helper : .administratorFallback
    }
}
