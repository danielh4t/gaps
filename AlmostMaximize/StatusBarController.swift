//
//  StatusBarController.swift
//  AlmostMaximize
//

import Cocoa
import SwiftUI

class StatusBarController {
    static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var visibilityObserver: NSKeyValueObservation?

    private init() {}

    func setup() {
        refreshVisibility()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refreshVisibility),
            name: UserDefaults.didChangeNotification,
            object: nil
        )
    }

    @objc func refreshVisibility() {
        let shouldHide = UserDefaults.standard.bool(forKey: "hideMenuBarIcon")
        if shouldHide {
            removeStatusItem()
        } else {
            if statusItem == nil {
                addStatusItem()
            } else {
                statusItem?.menu = createMenu()
            }
        }
    }

    private func addStatusItem() {
        guard statusItem == nil else { return }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "rectangle.center.inset.filled", accessibilityDescription: "Almost Maximize")
            button.image?.isTemplate = true
        }

        statusItem?.menu = createMenu()
        statusItem?.behavior = .removalAllowed

        visibilityObserver = statusItem?.observe(\.isVisible, options: [.old, .new]) { [weak self] _, change in
            if change.oldValue == true && change.newValue == false {
                UserDefaults.standard.set(true, forKey: "hideMenuBarIcon")
                self?.removeStatusItem()
            }
        }
    }

    private func removeStatusItem() {
        guard let item = statusItem else { return }
        visibilityObserver?.invalidate()
        visibilityObserver = nil
        NSStatusBar.system.removeStatusItem(item)
        statusItem = nil
    }

    private func createMenu() -> NSMenu {
        let menu = NSMenu()

        let actionItem = NSMenuItem(
            title: "Almost Maximize",
            action: #selector(triggerAlmostMaximize),
            keyEquivalent: ""
        )
        actionItem.target = self
        updateMenuItemShortcut(actionItem)
        menu.addItem(actionItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(
            title: "Settings...",
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.keyEquivalentModifierMask = .command
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        let hideIconItem = NSMenuItem(
            title: "Hide Menu Bar Icon",
            action: #selector(hideMenuBarIcon),
            keyEquivalent: ""
        )
        hideIconItem.target = self
        menu.addItem(hideIconItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "Quit Almost Maximize",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.keyEquivalentModifierMask = .command
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    private func updateMenuItemShortcut(_ menuItem: NSMenuItem) {
        let shortcut = ShortcutManager.shared.shortcut(for: .almostMaximize)
        menuItem.keyEquivalent = shortcut.keyEquivalentString
        menuItem.keyEquivalentModifierMask = shortcut.modifiers
    }

    @objc private func triggerAlmostMaximize() {
        WindowManager.shared.almostMaximize()
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            let settingsView = SettingsView()
            settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 420, height: 360),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            settingsWindow?.title = "Almost Maximize Settings"
            settingsWindow?.contentView = NSHostingView(rootView: settingsView)
            settingsWindow?.center()
            settingsWindow?.isReleasedWhenClosed = false
        }

        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func hideMenuBarIcon() {
        UserDefaults.standard.set(true, forKey: "hideMenuBarIcon")
        refreshVisibility()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    func forceShowMenu() {
        if statusItem == nil {
            addStatusItem()
        }
        statusItem?.button?.performClick(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.refreshVisibility()
        }
    }
}
