//
//  SettingsView.swift
//  Gaps
//

import SwiftUI
import ServiceManagement
import AppKit

struct SettingsView: View {
    @AppStorage("marginXPercent") private var marginXPercent: Double = 0.02
    @AppStorage("marginYPercent") private var marginYPercent: Double = 0.02
    @AppStorage("hideMenuBarIcon") private var hideMenuBarIcon: Bool = false
    @StateObject private var shortcutManager = ShortcutManager.shared
    @State private var launchAtLogin: Bool = false
    @State private var localMonitor: Any?
    @State private var accessibilityEnabled: Bool = AXIsProcessTrusted()

    static let marginRange: ClosedRange<Double> = 0.005...0.05
    static let marginStep: Double = 0.0025

    /// Trims trailing zeros so 0.5, 1.25 and 5 all read naturally.
    static func percentText(_ value: Double) -> String {
        String(format: "%g", (value * 10_000).rounded() / 100)
    }

    private func clampMarginsToRange() {
        marginXPercent = min(max(marginXPercent, Self.marginRange.lowerBound), Self.marginRange.upperBound)
        marginYPercent = min(max(marginYPercent, Self.marginRange.lowerBound), Self.marginRange.upperBound)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            marginSection
            Divider()
            shortcutsSection
            Divider()
            preferencesSection
            Divider()
            accessibilityRow
        }
        .padding(24)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(white: 0.08))
        .preferredColorScheme(.dark)
        .onAppear {
            clampMarginsToRange()
            loadLaunchAtLoginState()
            refreshAccessibilityState()
        }
        .onDisappear {
            stopRecording()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshAccessibilityState()
        }
    }

    private var marginSection: some View {
        VStack(spacing: 14) {
            marginRow("Horizontal", value: $marginXPercent)
            marginRow("Vertical", value: $marginYPercent)
        }
    }

    private func marginRow(_ title: String, value: Binding<Double>) -> some View {
        HStack(spacing: 14) {
            Text(title)
                .frame(width: 80, alignment: .leading)
            Slider(value: value, in: Self.marginRange, step: Self.marginStep)
                .labelsHidden()
                .tint(.white)
            Text("\(Self.percentText(value.wrappedValue))%")
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .trailing)
        }
    }

    private var shortcutsSection: some View {
        VStack(spacing: 14) {
            ForEach(ShortcutAction.allCases) { action in
                SettingRow(title: action.title) {
                    Button {
                        toggleRecording(for: action)
                    } label: {
                        Text(displayText(for: action))
                            .monospacedDigit()
                            .foregroundStyle(shortcutManager.recordingAction == action ? .primary : .secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(.white.opacity(shortcutManager.recordingAction == action ? 0.16 : 0.07))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingRow(title: "Launch at Login") {
                Toggle("", isOn: $launchAtLogin)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
            .onChange(of: launchAtLogin) { _, newValue in
                updateLaunchAtLogin(enabled: newValue)
            }

            VStack(alignment: .leading, spacing: 4) {
                SettingRow(title: "Hide Menu Bar Icon") {
                    Toggle("", isOn: $hideMenuBarIcon)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                if hideMenuBarIcon {
                    Text("Reopen with \(shortcutManager.shortcut(for: .openSettings).displayString)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var accessibilityRow: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(accessibilityEnabled ? Color.green : Color.orange)
                .frame(width: 7, height: 7)
            Text(accessibilityEnabled ? "Accessibility granted" : "Accessibility needed")
                .foregroundStyle(.secondary)
            Spacer()
            if !accessibilityEnabled {
                Button("Open Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.link)
            }
        }
        .font(.callout)
    }

    private func displayText(for action: ShortcutAction) -> String {
        shortcutManager.recordingAction == action ? "Press keys…" : shortcutManager.shortcut(for: action).displayString
    }

    private func buttonTitle(for action: ShortcutAction) -> String {
        shortcutManager.recordingAction == action ? "Cancel" : "Record"
    }

    private func toggleRecording(for action: ShortcutAction) {
        if shortcutManager.recordingAction == action {
            stopRecording()
        } else {
            startRecording(for: action)
        }
    }

    private func startRecording(for action: ShortcutAction) {
        stopRecording()
        shortcutManager.beginRecording(action)

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let modifierMask: NSEvent.ModifierFlags = [.control, .command, .shift, .option]
            let modifiers = event.modifierFlags.intersection(modifierMask)

            guard !modifiers.isEmpty else { return event }

            if event.keyCode == 53 {
                stopRecording()
                return nil
            }

            shortcutManager.updateShortcut(for: action, keyCode: event.keyCode, modifiers: modifiers)
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        shortcutManager.stopRecording()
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

    private func refreshAccessibilityState() {
        accessibilityEnabled = AXIsProcessTrusted()
    }
}

private struct SettingRow<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            trailing
        }
    }
}

#Preview {
    SettingsView()
}
