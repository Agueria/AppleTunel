import AppleTunelCore
import SwiftUI

struct MenuBarView: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(model.isOn ? Color.green.opacity(0.16) : Color.primary.opacity(0.06))
                        .frame(width: 36, height: 36)
                    Image(systemName: model.isOn ? "shield.lefthalf.filled" : "shield")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(model.isOn ? Color.green : Color.secondary)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.appName)
                        .font(.headline)
                    Text(model.isOn ? L10n.statusOn : L10n.statusOff)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if model.isBusy {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text(model.isOn ? L10n.statusOn : L10n.statusOff)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(model.isOn ? Color.green.opacity(0.16) : Color.primary.opacity(0.06))
                        )
                        .foregroundStyle(model.isOn ? Color.green : Color.secondary)
                }
            }

            Button(model.isOn ? L10n.disable : L10n.enable) {
                model.toggle()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(model.isOn ? Color.secondary : Color.accentColor)
            .frame(maxWidth: .infinity)
            .disabled(model.isBusy)

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.method)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker(L10n.method, selection: $model.settings.automaticMethod) {
                    Text(L10n.automatic).tag(true)
                    Text(L10n.manual).tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .onChange(of: model.settings.automaticMethod) { _, _ in
                    model.persistSettings()
                }

                if !model.settings.automaticMethod {
                    HStack {
                        Text(model.settings.method.titleTR)
                            .font(.callout)
                        Spacer()
                        SettingsLink {
                            Text(L10n.customize)
                        }
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.04))
            )

            HStack(spacing: 12) {
                Button(L10n.test) { model.runDiagnostics() }
                    .disabled(model.isBusy)
                SettingsLink {
                    Text(L10n.settings)
                }
                Spacer()
                Button(L10n.quit) { model.quit() }
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)

            Text(L10n.menuHint)
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if let error = model.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
            }

            if !model.lastReport.isEmpty {
                Divider()
                ScrollView {
                    Text(model.lastReport)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 140)
                Button(L10n.copyReport) { model.copyReport() }
                    .buttonStyle(.borderless)
            }
        }
        .padding(16)
        .frame(width: 340)
        .alert(L10n.confirmPACTitle, isPresented: $model.pendingEnable) {
            Button(L10n.confirm) { model.confirmEnable() }
            Button(L10n.cancel, role: .cancel) { model.cancelEnable() }
        } message: {
            Text(L10n.confirmPACBody)
        }
    }
}
