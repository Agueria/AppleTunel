import Foundation
import NetworkExtension
import AppleTunelCore

#if APPLETUNEL_ENABLE_NE
final class TransparentProxyProvider: NETransparentProxyProvider {
    override func startProxy(options: [String: Any]? = nil, completionHandler: @escaping (Error?) -> Void) {
        let settings = NETransparentProxyNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        setTunnelNetworkSettings(settings, completionHandler: completionHandler)
    }

    override func stopProxy(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    override func handleNewFlow(_ flow: NEAppProxyFlow) -> Bool {
        // Returning false lets the flow continue directly if the engine is unavailable.
        return false
    }
}

enum TransparentProxyRuntime {
    static func start() {
        autoreleasepool {
            NEProvider.startSystemExtensionMode()
        }
        dispatchMain()
    }
}
#endif
