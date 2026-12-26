import AppKit
import AppleTunelCore
import Foundation
import Observation
import ServiceManagement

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

    static let shared = AppModel()
    let session = TunnelSession()

    init() {
        session.recoverIfNeeded()
        refreshStatus()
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
        refreshStatus()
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
