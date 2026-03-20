//
//  ShortcutManager.swift
//  AlmostMaximize
//

import Cocoa

struct Shortcut: Equatable {
    var keyCode: UInt16
    var modifiers: NSEvent.ModifierFlags

    var displayString: String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        result += keyCodeToString(keyCode)
        return result
    }

    private func keyCodeToString(_ keyCode: UInt16) -> String {
        let keyMap: [UInt16: String] = [
            0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
            8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
            16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
            23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
            30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 37: "L",
            38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",", 44: "/",
            45: "N", 46: "M", 47: ".", 49: "Space", 50: "`",
            36: "↩", 48: "⇥", 51: "⌫", 53: "⎋",
            123: "←", 124: "→", 125: "↓", 126: "↑"
        ]
        return keyMap[keyCode] ?? "?"
    }

    var keyEquivalentString: String {
        let keyMap: [UInt16: String] = [
            0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x",
            8: "c", 9: "v", 11: "b", 12: "q", 13: "w", 14: "e", 15: "r",
            16: "y", 17: "t", 31: "o", 32: "u", 34: "i", 35: "p", 37: "l",
            38: "j", 40: "k", 45: "n", 46: "m"
        ]
        return keyMap[keyCode] ?? ""
    }
}

enum ShortcutAction: String, CaseIterable, Identifiable {
    case almostMaximize
    case openSettings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .almostMaximize:
            return "Almost Maximize"
        case .openSettings:
            return "Open Settings"
        }
    }

    var description: String {
        switch self {
        case .almostMaximize:
            return "Resize the focused window using the current margin."
        case .openSettings:
            return "Bring back the settings window when the menu bar icon is hidden."
        }
    }

    var defaultShortcut: Shortcut {
        switch self {
        case .almostMaximize:
            return Shortcut(keyCode: 8, modifiers: [.control, .option])
        case .openSettings:
            return Shortcut(keyCode: 1, modifiers: [.control, .option, .command])
        }
    }

    var keyCodeDefaultsKey: String {
        switch self {
        case .almostMaximize:
            return "shortcutKeyCode"
        case .openSettings:
            return "openSettingsShortcutKeyCode"
        }
    }

    var modifiersDefaultsKey: String {
        switch self {
        case .almostMaximize:
            return "shortcutModifiers"
        case .openSettings:
            return "openSettingsShortcutModifiers"
        }
    }
}

class ShortcutManager: ObservableObject {
    static let shared = ShortcutManager()

    @Published private(set) var shortcuts: [ShortcutAction: Shortcut]
    @Published var recordingAction: ShortcutAction?

    var isRecording: Bool {
        recordingAction != nil
    }

    private init() {
        var loadedShortcuts: [ShortcutAction: Shortcut] = [:]

        for action in ShortcutAction.allCases {
            let keyCode = UserDefaults.standard.object(forKey: action.keyCodeDefaultsKey) as? UInt16 ?? action.defaultShortcut.keyCode
            let modifiersRaw = UserDefaults.standard.object(forKey: action.modifiersDefaultsKey) as? UInt ?? action.defaultShortcut.modifiers.rawValue
            loadedShortcuts[action] = Shortcut(keyCode: keyCode, modifiers: NSEvent.ModifierFlags(rawValue: modifiersRaw))
        }

        shortcuts = loadedShortcuts
    }

    func shortcut(for action: ShortcutAction) -> Shortcut {
        shortcuts[action] ?? action.defaultShortcut
    }

    func beginRecording(_ action: ShortcutAction) {
        recordingAction = action
    }

    func stopRecording() {
        recordingAction = nil
    }

    func updateShortcut(for action: ShortcutAction, keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
        let newShortcut = Shortcut(keyCode: keyCode, modifiers: modifiers)

        if let existingAction = ShortcutAction.allCases.first(where: { $0 != action && shortcut(for: $0) == newShortcut }) {
            let previousShortcut = shortcut(for: action)
            shortcuts[existingAction] = previousShortcut
            persist(shortcut: previousShortcut, for: existingAction)
        }

        shortcuts[action] = newShortcut
        persist(shortcut: newShortcut, for: action)
        NotificationCenter.default.post(name: NSNotification.Name("ShortcutDidChange"), object: nil)
    }

    private func persist(shortcut: Shortcut, for action: ShortcutAction) {
        UserDefaults.standard.set(shortcut.keyCode, forKey: action.keyCodeDefaultsKey)
        UserDefaults.standard.set(shortcut.modifiers.rawValue, forKey: action.modifiersDefaultsKey)
    }
}
