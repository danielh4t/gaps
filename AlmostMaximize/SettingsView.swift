//
//  SettingsView.swift
//  AlmostMaximize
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
        ZStack {
            glassBackground

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    heroSection
                    marginSection
                    shortcutsSection
                    preferencesSection
                }
                .padding(28)
            }
        }
        .frame(width: 720, height: 620)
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

    private var glassBackground: some View {
        LinearGradient(
            colors: [
                Color(red: 0.08, green: 0.10, blue: 0.16),
                Color(red: 0.11, green: 0.14, blue: 0.22),
                Color(red: 0.18, green: 0.13, blue: 0.26)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            Circle()
                .fill(Color.white.opacity(0.16))
                .blur(radius: 120)
                .offset(x: -180, y: -160)
        )
        .overlay(
            Circle()
                .fill(Color.cyan.opacity(0.18))
                .blur(radius: 120)
                .offset(x: 180, y: 220)
        )
        .ignoresSafeArea()
    }

    private var heroSection: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Almost Maximize")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("A premium control surface for shaping focused windows with elegant spacing and fast recovery.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    GlassBadge(text: "H \(Self.percentText(marginXPercent))%", systemImage: "arrow.left.and.right")
                    GlassBadge(text: "V \(Self.percentText(marginYPercent))%", systemImage: "arrow.up.and.down")
                    GlassBadge(text: shortcutManager.shortcut(for: .almostMaximize).displayString, systemImage: "command")
                }
            }

            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(.white.opacity(0.10))
                    .frame(width: 148, height: 148)
                    .overlay(
                        RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .stroke(.white.opacity(0.18), lineWidth: 1)
                    )

                Image(systemName: "macwindow.badge.plus")
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.94))
            }
        }
        .padding(26)
        .background(glassPanel(fillOpacity: 0.16))
    }

    private var marginSection: some View {
        GlassSection(title: "Spatial Balance", subtitle: "Use negative space to reduce visual pressure while keeping the active window dominant.", systemImage: "scale.3d") {
            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(Self.percentText(marginXPercent))%")
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Horizontal margin")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.70))
                        }

                        Spacer()

                        VStack(alignment: .leading, spacing: 8) {
                            GlassMetric(label: "Usable width", value: String(format: "%.1f%%", (1 - marginXPercent * 2) * 100))
                            GlassMetric(label: "Adjustment range", value: "0.5%–5%")
                        }
                    }

                    Slider(value: $marginXPercent, in: Self.marginRange, step: Self.marginStep)
                        .tint(.white)

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(Self.percentText(marginYPercent))%")
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Vertical margin")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.70))
                        }

                        Spacer()

                        VStack(alignment: .leading, spacing: 8) {
                            GlassMetric(label: "Usable height", value: String(format: "%.1f%%", (1 - marginYPercent * 2) * 100))
                            GlassMetric(label: "Adjustment range", value: "0.5%–5%")
                        }
                    }

                    Slider(value: $marginYPercent, in: Self.marginRange, step: Self.marginStep)
                        .tint(.white)
                }

                GeometryReader { proxy in
                    let hInset = max(18, proxy.size.width * marginXPercent * 0.8)
                    let vInset = max(6, proxy.size.height * marginYPercent * 0.8)

                    ZStack {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(.white.opacity(0.08))

                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(0.35),
                                        Color.cyan.opacity(0.22),
                                        Color.white.opacity(0.14)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .padding(.horizontal, hInset)
                            .padding(.vertical, vInset)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(.white.opacity(0.20), lineWidth: 1)
                                    .padding(.horizontal, hInset)
                                    .padding(.vertical, vInset)
                            )
                    }
                }
                .frame(height: 104)
            }
        }
    }

    private var shortcutsSection: some View {
        GlassSection(title: "Fluid Shortcuts", subtitle: "Capture gestures that feel like part of the system, not an extra layer on top of it.", systemImage: "sparkles") {
            VStack(spacing: 12) {
                ForEach(ShortcutAction.allCases) { action in
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(action.title)
                                .font(.headline)
                                .foregroundStyle(.white)
                            Text(action.description)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.70))
                        }

                        Spacer()

                        Text(displayText(for: action))
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(.white.opacity(0.12))
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(.white.opacity(0.20), lineWidth: 1)
                            )

                        Button(buttonTitle(for: action)) {
                            toggleRecording(for: action)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            Capsule(style: .continuous)
                                .fill(shortcutManager.recordingAction == action ? .white.opacity(0.24) : .white.opacity(0.12))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(.white.opacity(0.24), lineWidth: 1)
                        )
                        .foregroundStyle(.white)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(.white.opacity(0.06))
                    )
                }
            }
        }
    }

    private var preferencesSection: some View {
        GlassSection(title: "Presence", subtitle: "Keep the app quietly available with recoverable, system-aware behavior.", systemImage: "circle.grid.2x2") {
            VStack(spacing: 12) {
                GlassToggleRow(
                    title: "Launch at Login",
                    subtitle: "Open automatically when your Mac session starts.",
                    isOn: $launchAtLogin
                )
                .onChange(of: launchAtLogin) { _, newValue in
                    updateLaunchAtLogin(enabled: newValue)
                }

                GlassToggleRow(
                    title: "Hide Menu Bar Icon",
                    subtitle: hideMenuBarIcon
                    ? "Reopen settings with \(shortcutManager.shortcut(for: .openSettings).displayString)."
                    : "Leave the status item visible for instant access.",
                    isOn: $hideMenuBarIcon
                )

                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: accessibilityEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(accessibilityEnabled ? Color.green.opacity(0.95) : Color.orange.opacity(0.95))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(accessibilityEnabled ? "Accessibility connected" : "Accessibility still needed")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(accessibilityEnabled
                             ? "Window actions are fully available."
                             : "Enable Almost Maximize in System Settings to control other app windows.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.white.opacity(0.07))
                )
            }
        }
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

    private func glassPanel(fillOpacity: Double) -> some View {
        RoundedRectangle(cornerRadius: 30, style: .continuous)
            .fill(.white.opacity(fillOpacity))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(.white.opacity(0.20), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 28, x: 0, y: 18)
    }
}

private struct GlassSection<Content: View>: View {
    let title: String
    let subtitle: String
    let systemImage: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            content
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.08))
        )
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.16), radius: 24, x: 0, y: 14)
    }
}

private struct GlassBadge: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(.white.opacity(0.10))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(.white.opacity(0.18), lineWidth: 1)
            )
    }
}

private struct GlassMetric: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.white.opacity(0.68))
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
        }
        .font(.subheadline)
        .padding(.vertical, 2)
    }
}

private struct GlassToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(.white.opacity(0.85))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.white.opacity(0.06))
        )
    }
}

#Preview {
    SettingsView()
}
