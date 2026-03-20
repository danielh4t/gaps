//
//  AlmostMaximizeApp.swift
//  AlmostMaximize
//

import SwiftUI

@main
struct AlmostMaximizeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var eventMonitor: Any?
    private var accessibilityCheckTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !checkAccessibility() {
            startAccessibilityPolling()
        } else {
            setupApp()
        }
    }

    private func checkAccessibility() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    private func startAccessibilityPolling() {
        StatusBarController.shared.setup()

        accessibilityCheckTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
            if AXIsProcessTrusted() {
                timer.invalidate()
                self?.accessibilityCheckTimer = nil
                self?.registerGlobalShortcut()
                NotificationCenter.default.addObserver(
                    self!,
                    selector: #selector(self?.shortcutDidChange),
                    name: NSNotification.Name("ShortcutDidChange"),
                    object: nil
                )
            }
        }
    }

    private func setupApp() {
        StatusBarController.shared.setup()
        registerGlobalShortcut()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(shortcutDidChange),
            name: NSNotification.Name("ShortcutDidChange"),
            object: nil
        )
    }

    private func registerGlobalShortcut() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleGlobalKeyEvent(event)
        }
    }

    @objc private func shortcutDidChange() {
        registerGlobalShortcut()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
        accessibilityCheckTimer?.invalidate()
    }

    private func handleGlobalKeyEvent(_ event: NSEvent) {
        let modifierMask: NSEvent.ModifierFlags = [.control, .command, .shift, .option]
        let pressedModifiers = event.modifierFlags.intersection(modifierMask)

        let shortcutManager = ShortcutManager.shared

        if matchesShortcut(shortcutManager.shortcut(for: .openSettings), event: event, modifiers: pressedModifiers) {
            DispatchQueue.main.async {
                StatusBarController.shared.openSettings()
            }
            return
        }

        if matchesShortcut(shortcutManager.shortcut(for: .almostMaximize), event: event, modifiers: pressedModifiers) {
            DispatchQueue.main.async {
                WindowManager.shared.almostMaximize()
            }
        }
    }

    private func matchesShortcut(_ shortcut: Shortcut, event: NSEvent, modifiers: NSEvent.ModifierFlags) -> Bool {
        event.keyCode == shortcut.keyCode && modifiers == shortcut.modifiers
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if UserDefaults.standard.bool(forKey: "hideMenuBarIcon") {
            StatusBarController.shared.openSettings()
        } else {
            StatusBarController.shared.forceShowMenu()
        }
        return true
    }
}
