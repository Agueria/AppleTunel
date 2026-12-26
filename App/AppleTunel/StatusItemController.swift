import AppKit
import SwiftUI

@MainActor
final class StatusItemController: NSObject {
    static let shared = StatusItemController()

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var installed = false
    private var eventMonitor: Any?

    private var model: AppModel { AppModel.shared }

    func install() {
        installed = true
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "shield", accessibilityDescription: "AppleTunel")
            button.image?.isTemplate = true
            button.toolTip = "AppleTunel"
            button.target = self
            button.action = #selector(handleClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 340, height: 320)
        popover.contentViewController = NSHostingController(rootView: MenuBarView(model: model))
        self.popover = popover

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .rightMouseUp]) { [weak self] event in
            guard let self, let button = self.statusItem?.button, event.window == button.window else {
                return event
            }
            if event.type == .rightMouseUp {
                self.showContextMenu()
            }
            return nil
        }
        refreshIcon()
    }

    func refreshIcon() {
        guard installed else { return }
        let name = model.isOn ? "shield.lefthalf.filled" : "shield"
        statusItem?.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: "AppleTunel")
        statusItem?.button?.image?.isTemplate = true
        statusItem?.button?.appearsDisabled = false
    }

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePopover(sender)
            return
        }
        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showContextMenu()
        } else {
            togglePopover(sender)
        }
    }

    private func togglePopover(_ sender: NSStatusBarButton) {
        guard let popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu() {
        popover?.performClose(nil)
        let menu = NSMenu()
        menu.autoenablesItems = false

        let status = NSMenuItem(
            title: "AppleTunel  ·  \(model.statusText)",
            action: nil,
            keyEquivalent: ""
        )
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        let toggle = NSMenuItem(
            title: model.isOn ? L10n.disable : L10n.enable,
            action: #selector(togglePower),
            keyEquivalent: ""
        )
        toggle.target = self
        menu.addItem(toggle)

        let settings = NSMenuItem(title: L10n.settings, action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: L10n.quit, action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        if let button = statusItem?.button {
            menu.popUp(positioning: quit, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
        }
    }

    @objc private func togglePower() {
        model.toggle()
        refreshIcon()
    }

    @objc private func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quitApp() {
        model.quit()
    }
}
