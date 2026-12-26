import AppKit
import AppleTunelCore
import Network
import SwiftUI

@main
struct AppleTunelApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel.shared

    var body: some Scene {
        Settings {
            SettingsView(model: model)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let pathMonitor = NWPathMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--serve") {
            NSApp.setActivationPolicy(.prohibited)
            do {
                try AppModel.shared.session.startProxy()
                fputs("AppleTunel proxy listening on 127.0.0.1:\(AppModel.shared.session.boundPort)\n", stderr)
            } catch {
                fputs("failed to start proxy: \(error)\n", stderr)
                exit(1)
            }
            return
        }

        if CommandLine.arguments.contains("--uninstall") {
            try? AppModel.shared.session.uninstall(removeSupportFiles: true)
            exit(0)
        }

        NSApp.setActivationPolicy(.accessory)
        StatusItemController.shared.install()
        AppModel.shared.session.recoverIfNeeded()
        AppModel.shared.refreshPhase2()
        observeNetworkChanges()
    }

    func applicationWillTerminate(_ notification: Notification) {
        pathMonitor.cancel()
        AppModel.shared.session.stop()
    }

    private func observeNetworkChanges() {
        pathMonitor.pathUpdateHandler = { _ in
            DispatchQueue.main.async {
                AppModel.shared.handleNetworkChange()
            }
        }
        pathMonitor.start(queue: DispatchQueue.global(qos: .utility))

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                AppModel.shared.handleNetworkChange()
            }
        }
    }
}
