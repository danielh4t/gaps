//
//  SettingsView.swift
//  AlmostMaximize
//

import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @AppStorage("marginPercent") private var marginPercent: Double = 0.10
    @AppStorage("hideMenuBarIcon") private var hideMenuBarIcon: Bool = false
    @StateObject private var shortcutManager = ShortcutManager.shared
    @State private var launchAtLogin: Bool = false
    @State private var localMonitor: Any?

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Margin Size")
                        .font(.headline)

                    HStack {
                        Slider(value: $marginPercent, in: 0.02...0.25, step: 0.01)
                            .frame(width: 200)

                        Text("\(Int(marginPercent * 100))%")
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 40)
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Keyboard Shortcut")
                        .font(.headline)

                    HStack {
                        Text(shortcutManager.isRecording ? "Press keys..." : shortcutManager.currentShortcut.displayString)
                            .frame(width: 120, height: 24)
                            .background(Color(NSColor.controlBackgroundColor))
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
                            )

                        Button(shortcutManager.isRecording ? "Cancel" : "Record") {
                            toggleRecording()
                        }
                    }
                }
            }

            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        updateLaunchAtLogin(enabled: newValue)
                    }
            }

            Section {
                Toggle("Hide Menu Bar Icon", isOn: $hideMenuBarIcon)

                if hideMenuBarIcon {
                    Text("Relaunch app or use Spotlight to access settings")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 350, height: 280)
        .onAppear {
            loadLaunchAtLoginState()
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func toggleRecording() {
        if shortcutManager.isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        shortcutManager.isRecording = true

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let modifierMask: NSEvent.ModifierFlags = [.control, .command, .shift, .option]
            let modifiers = event.modifierFlags.intersection(modifierMask)

            // Require at least one modifier
            guard !modifiers.isEmpty else { return event }

            // Escape cancels recording
            if event.keyCode == 53 {
                self.stopRecording()
                return nil
            }

            self.shortcutManager.updateShortcut(keyCode: event.keyCode, modifiers: modifiers)
            self.stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        shortcutManager.isRecording = false
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
    }

    private func loadLaunchAtLoginState() {
        if #available(macOS 13.0, *) {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func updateLaunchAtLogin(enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    if SMAppService.mainApp.status == .enabled {
                        try? SMAppService.mainApp.unregister()
                    }
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Failed to update launch at login: \(error)")
            }
        }
    }
}

#Preview {
    SettingsView()
}
