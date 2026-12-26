import Foundation

public enum RecoverPolicy {
    public static func shouldRestoreLeftover(
        snapshotExists: Bool,
        proxyRunning: Bool,
        currentPACURL: String?,
        ourPACURL: String
    ) -> Bool {
        snapshotExists && !proxyRunning && currentPACURL == ourPACURL
    }
}
