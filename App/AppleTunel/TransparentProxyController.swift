import Foundation
import NetworkExtension
import Security
import SystemExtensions

enum TransparentProxyController {
    static let extensionIdentifier = "app.appletunel.AppleTunelProxy"

    static var isSupported: Bool {
        FileManager.default.fileExists(
            atPath: Bundle.main.bundleURL
                .appendingPathComponent("Contents/Library/SystemExtensions/\(extensionIdentifier).systemextension")
                .path
        ) && hasNetworkExtensionEntitlement
    }

    static var hasNetworkExtensionEntitlement: Bool {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let value = SecTaskCopyValueForEntitlement(
            task,
            "com.apple.developer.networking.networkextension" as CFString,
            nil
        )
        return value != nil
    }

    static func activate(completion: @escaping @Sendable (String?) -> Void) {
        guard isSupported else {
            completion("unavailable")
            return
        }
        let request = OSSystemExtensionRequest.activationRequest(
            forExtensionWithIdentifier: extensionIdentifier,
            queue: .main
        )
        let delegate = ExtensionDelegate(completion: completion)
        request.delegate = delegate
        ExtensionDelegate.retain(delegate)
        OSSystemExtensionManager.shared.submitRequest(request)
    }
}

private final class ExtensionDelegate: NSObject, OSSystemExtensionRequestDelegate {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var retained: [ExtensionDelegate] = []

    private let completion: @Sendable (String?) -> Void

    init(completion: @escaping @Sendable (String?) -> Void) {
        self.completion = completion
    }

    static func retain(_ delegate: ExtensionDelegate) {
        lock.lock()
        retained.append(delegate)
        lock.unlock()
    }

    private static func release(_ delegate: ExtensionDelegate) {
        lock.lock()
        retained.removeAll { $0 === delegate }
        lock.unlock()
    }

    func request(
        _ request: OSSystemExtensionRequest,
        didFinishWithResult result: OSSystemExtensionRequest.Result
    ) {
        completion(nil)
        Self.release(self)
        startManager()
    }

    func request(_ request: OSSystemExtensionRequest, didFailWithError error: Error) {
        completion(String(describing: error))
        Self.release(self)
    }

    func requestNeedsUserApproval(_ request: OSSystemExtensionRequest) {}

    func request(
        _ request: OSSystemExtensionRequest,
        actionForReplacingExtension existing: OSSystemExtensionProperties,
        withExtension ext: OSSystemExtensionProperties
    ) -> OSSystemExtensionRequest.ReplacementAction {
        .replace
    }

    private func startManager() {
        NETransparentProxyManager.loadAllFromPreferences { managers, _ in
            let manager = managers?.first ?? NETransparentProxyManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = TransparentProxyController.extensionIdentifier
            proto.serverAddress = "127.0.0.1"
            manager.protocolConfiguration = proto
            manager.localizedDescription = "AppleTunel"
            manager.isEnabled = true
            manager.saveToPreferences { error in
                guard error == nil else { return }
                manager.loadFromPreferences { _ in
                    try? manager.connection.startVPNTunnel()
                }
            }
        }
    }
}
