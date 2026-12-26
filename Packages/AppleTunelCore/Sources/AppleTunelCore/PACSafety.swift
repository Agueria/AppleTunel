import Foundation

public enum PACSafety {
    public static func canEnable(proxyListening: Bool) -> Bool {
        proxyListening
    }

    public static func shouldDisable(pacEnabled: Bool, proxyListening: Bool, restarting: Bool = false) -> Bool {
        pacEnabled && !proxyListening && !restarting
    }
}
