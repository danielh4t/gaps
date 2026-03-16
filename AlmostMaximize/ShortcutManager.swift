//
//  ShortcutManager.swift
//  AlmostMaximize
//

import Cocoa

struct Shortcut {
    var keyCode: UInt16
    var modifiers: NSEvent.ModifierFlags

    static let `default` = Shortcut(keyCode: 8, modifiers: [.control, .option]) // Ctrl+Option+C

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

class ShortcutManager: ObservableObject {
    static let shared = ShortcutManager()

    private let keyCodeKey = "shortcutKeyCode"
    private let modifiersKey = "shortcutModifiers"

    @Published var currentShortcut: Shortcut
    @Published var isRecording = false

    private init() {
        let keyCode = UserDefaults.standard.object(forKey: keyCodeKey) as? UInt16 ?? Shortcut.default.keyCode
        let modifiersRaw = UserDefaults.standard.object(forKey: modifiersKey) as? UInt ?? Shortcut.default.modifiers.rawValue
        currentShortcut = Shortcut(keyCode: keyCode, modifiers: NSEvent.ModifierFlags(rawValue: modifiersRaw))
    }

    func updateShortcut(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
        currentShortcut = Shortcut(keyCode: keyCode, modifiers: modifiers)
        UserDefaults.standard.set(keyCode, forKey: keyCodeKey)
        UserDefaults.standard.set(modifiers.rawValue, forKey: modifiersKey)
        NotificationCenter.default.post(name: NSNotification.Name("ShortcutDidChange"), object: nil)
    }
}
