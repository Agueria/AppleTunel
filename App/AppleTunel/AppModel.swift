import AppKit
import AppleTunelCore
import Foundation
import Observation
import ServiceManagement
import UniformTypeIdentifiers

@MainActor
@Observable
final class AppModel {
    var settings = SettingsStore.load()
    var isOn = false
    var isBusy = false
    var statusText = L10n.statusOff
    var lastReport = ""
    var lastError: String?
    var pendingEnable = false
    var suggestedExclusions: [String] = []
    var phase2Available = false
    var installedProxiedApps: [ProxiedAppCandidate] = ProxiedAppLaunch.installedCandidates()

    static let shared = AppModel()
    let session = TunnelSession()

    init() {
        session.recoverIfNeeded()
        applyLoginItem()
        refreshStatus()
        refreshPhase2()
    }

    func toggle() {
        if isOn {
            disable()
        } else {
            pendingEnable = true
        }
    }

    func confirmEnable() {
        pendingEnable = false
        enable()
    }

    func cancelEnable() {
        pendingEnable = false
    }

    func enable() {
        isBusy = true
        lastError = nil
        Task {
            do {
                try session.updateSettings(settings)
                try session.startProxy()
                if settings.automaticMethod {
                    await selectMethod(keepPAC: false)
                }
                try session.enableSystemPAC()
                isOn = true
                refreshPhase2()
            } catch {
                lastError = String(describing: error)
                session.stop()
                isOn = false
            }
            isBusy = false
            refreshStatus()
        }
    }

    func disable() {
        isBusy = true
        session.stop()
        isOn = false
        isBusy = false
        refreshStatus()
    }

    func runDiagnostics() {
        isBusy = true
        Task {
            if !session.isRunning {
                try? session.startProxy()
            }
            let report = await Diagnostics.run(proxyPort: session.boundPort, method: settings.method)
            lastReport = report.text
            suggestedExclusions = Diagnostics.exclusionSuggestions(from: Diagnostics.findings(from: report))
                .filter { !settings.exclusions.contains($0) }
            isBusy = false
        }
    }

    func copyReport() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lastReport, forType: .string)
    }

    func addExclusion(_ raw: String) {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !value.isEmpty, !settings.exclusions.contains(value) else { return }
        settings.exclusions.append(value)
        persistSettings()
    }

    func removeExclusion(_ value: String) {
        settings.exclusions.removeAll { $0 == value }
        persistSettings()
    }

    func persistSettings() {
        try? session.updateSettings(settings)
        applyLoginItem()
        refreshStatus()
    }

    func excludeSuggested(_ host: String) {
        addExclusion(host)
        suggestedExclusions.removeAll { $0 == host }
    }

    func launchProxiedApp(at path: String) {
        lastError = nil
        do {
            if !session.isRunning {
                try session.startProxy()
            }
            let url = URL(fileURLWithPath: path)
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.environment = ProxiedAppLaunch.environment(host: "127.0.0.1", port: session.boundPort)
            NSWorkspace.shared.openApplication(at: url, configuration: configuration) { [weak self] _, error in
                Task { @MainActor in
                    if let error {
                        self?.lastError = String(describing: error)
                    }
                }
            }
        } catch {
            lastError = String(describing: error)
        }
    }

    func chooseAndLaunchApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        launchProxiedApp(at: url.path)
    }

    func refreshPhase2() {
        phase2Available = TransparentProxyController.isSupported
        if phase2Available, isOn {
            TransparentProxyController.activate { [weak self] error in
                Task { @MainActor in
                    if let error, error != "unavailable" {
                        self?.lastError = error
                    }
                }
            }
        }
    }

    private func applyLoginItem() {
        do {
            if settings.launchAtLogin {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            lastError = String(describing: error)
        }
    }

    func handleNetworkChange() {
        let plan = session.handleNetworkChange()
        if session.pacEnabled {
            isOn = session.isRunning
        }
        refreshStatus()
        if plan.remeasure {
            Task { await selectMethod(keepPAC: true) }
        }
    }

    func registerHelper() {
        do {
            try SMAppService.daemon(plistName: "app.appletunel.helper.plist").register()
            lastError = nil
        } catch {
            lastError = String(describing: error)
        }
        refreshStatus()
    }

    func uninstall() {
        do {
            try session.uninstall(removeSupportFiles: true)
            settings.launchAtLogin = false
            applyLoginItem()
            isOn = false
            refreshStatus()
        } catch {
            lastError = String(describing: error)
        }
    }

    func quit() {
        session.stop()
        NSApp.terminate(nil)
    }

    private func selectMethod(keepPAC: Bool) async {
        let original = settings.method
        isBusy = true
        for method in DesyncMethod.automaticOrder {
            if keepPAC {
                settings.method = method
                try? session.updateSettings(settings)
                try? session.restartProxyKeepingPAC()
            } else {
                session.stop()
                settings.method = method
                try? session.updateSettings(settings)
                try? session.startProxy()
            }
            let result = await AutoMethod.measure(proxyPort: session.boundPort, method: method)
            if result.passed {
                try? session.saveSelectedMethod(method)
                isBusy = false
                refreshStatus()
                return
            }
        }
        settings.method = original
        try? session.updateSettings(settings)
        if keepPAC {
            try? session.restartProxyKeepingPAC()
        } else {
            try? session.startProxy()
        }
        isBusy = false
        refreshStatus()
    }

    private func refreshStatus() {
        statusText = isOn ? L10n.statusOn : L10n.statusOff
        StatusItemController.shared.refreshIcon()
    }
}
