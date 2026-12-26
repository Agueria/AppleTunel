import AppleTunelCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel
    @State private var draft = ""
    @State private var confirmUninstall = false

    var body: some View {
        Form {
            Section(L10n.status) {
                LabeledContent(L10n.appName, value: model.statusText)
                LabeledContent(L10n.method, value: model.settings.automaticMethod ? L10n.automatic : model.settings.method.titleTR)
                LabeledContent(L10n.helper, value: model.session.helperReachable ? L10n.helperReady : L10n.helperFallback)
                LabeledContent(L10n.phase2Status, value: model.phase2Available ? L10n.phase2Ready : L10n.phase2Unavailable)
                Text(L10n.phase2Note)
                    .foregroundStyle(.secondary)
                Button(L10n.registerHelper) {
                    model.registerHelper()
                }
                Toggle(L10n.launchAtLogin, isOn: $model.settings.launchAtLogin)
                    .onChange(of: model.settings.launchAtLogin) { _, _ in
                        model.persistSettings()
                    }
                Text(L10n.launchAtLoginHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(L10n.customize) {
                Toggle(L10n.automatic, isOn: $model.settings.automaticMethod)
                    .onChange(of: model.settings.automaticMethod) { _, _ in
                        model.persistSettings()
                    }
                Picker(L10n.method, selection: $model.settings.method) {
                    ForEach(DesyncMethod.allCases, id: \.self) { method in
                        Text(method.titleTR).tag(method)
                    }
                }
                .disabled(model.settings.automaticMethod)
                .onChange(of: model.settings.method) { _, _ in
                    model.persistSettings()
                }
                Text(L10n.customizeHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(L10n.exclusions) {
                ForEach(model.settings.exclusions, id: \.self) { domain in
                    HStack {
                        Text(domain)
                        Spacer()
                        Button(role: .destructive) {
                            model.removeExclusion(domain)
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                    }
                }
                HStack {
                    TextField("example.com", text: $draft)
                    Button(L10n.addExclusion) {
                        model.addExclusion(draft)
                        draft = ""
                    }
                }
                Text(L10n.exclusionHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !model.suggestedExclusions.isEmpty {
                    Text(L10n.suggestedExclusions)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(model.suggestedExclusions, id: \.self) { host in
                        HStack {
                            Text(host)
                            Spacer()
                            Button(L10n.addSuggestedExclusion) {
                                model.excludeSuggested(host)
                            }
                        }
                    }
                }
            }

            Section(L10n.proxiedApps) {
                ForEach(model.installedProxiedApps, id: \.path) { app in
                    Button(app.name) {
                        model.launchProxiedApp(at: app.path)
                    }
                }
                Button(L10n.chooseApp) {
                    model.chooseAndLaunchApp()
                }
                Text(L10n.proxiedAppsHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(L10n.diagnostics) {
                Button(L10n.test) { model.runDiagnostics() }
                if !model.lastReport.isEmpty {
                    Text(model.lastReport)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                    Button(L10n.copyReport) { model.copyReport() }
                }
                if !model.suggestedExclusions.isEmpty {
                    ForEach(model.suggestedExclusions, id: \.self) { host in
                        Button("\(L10n.addSuggestedExclusion) \(host)") {
                            model.excludeSuggested(host)
                        }
                    }
                }
            }

            Section(L10n.uninstall) {
                Button(L10n.uninstall, role: .destructive) {
                    confirmUninstall = true
                }
                Text(L10n.uninstallHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 500, minHeight: 640)
        .navigationTitle(L10n.settings)
        .alert(L10n.uninstall, isPresented: $confirmUninstall) {
            Button(L10n.uninstall, role: .destructive) { model.uninstall() }
            Button(L10n.cancel, role: .cancel) {}
        } message: {
            Text(L10n.uninstallHint)
        }
    }
}
