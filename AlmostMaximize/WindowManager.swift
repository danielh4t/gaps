//
//  WindowManager.swift
//  AlmostMaximize
//

import Cocoa

class WindowManager {
    static let shared = WindowManager()

    private init() {}

    func almostMaximize() {
        guard let window = getFocusedWindow() else {
            NSSound.beep()
            return
        }

        guard let screen = getScreenForWindow(window) ?? NSScreen.main else { return }

        let rawX = CGFloat(UserDefaults.standard.double(forKey: "marginXPercent"))
        let rawY = CGFloat(UserDefaults.standard.double(forKey: "marginYPercent"))
        let marginXPercent = rawX > 0 ? rawX : 0.10
        let marginYPercent = rawY > 0 ? rawY : 0.10

        let visibleFrame = screen.visibleFrame
        let screenFrame = screen.frame

        let marginX = visibleFrame.width * marginXPercent
        let marginY = visibleFrame.height * marginYPercent
        let newWidth = visibleFrame.width - (marginX * 2)
        let newHeight = visibleFrame.height - (marginY * 2)

        let newX = visibleFrame.origin.x + marginX
        let cocoaY = visibleFrame.origin.y + marginY

        // Convert from Cocoa coordinates (origin bottom-left) to CG coordinates (origin top-left)
        let primaryScreenHeight = NSScreen.screens.first?.frame.height ?? screenFrame.height
        let newY = primaryScreenHeight - cocoaY - newHeight

        let newSize = CGSize(width: newWidth, height: newHeight)
        let newPosition = CGPoint(x: newX, y: newY)

        setWindowSize(window, newSize)
        setWindowPosition(window, newPosition)
        setWindowSize(window, newSize)
    }

    private func getScreenForWindow(_ window: AXUIElement) -> NSScreen? {
        var positionValue: AnyObject?
        let posResult = AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue)
        guard posResult == .success else { return nil }

        var position = CGPoint.zero
        AXValueGetValue(positionValue as! AXValue, .cgPoint, &position)

        // Convert from CG coordinates to Cocoa coordinates for screen matching
        let primaryScreenHeight = NSScreen.screens.first?.frame.height ?? 0
        let cocoaY = primaryScreenHeight - position.y
        let windowPoint = NSPoint(x: position.x, y: cocoaY)

        for screen in NSScreen.screens {
            if screen.frame.contains(windowPoint) {
                return screen
            }
        }

        return nil
    }

    private func getFocusedWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)

        var window: AnyObject?
        let result = AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &window)
        guard result == .success else { return nil }

        return (window as! AXUIElement)
    }

    private func setWindowPosition(_ window: AXUIElement, _ point: CGPoint) {
        var point = point
        guard let value = AXValueCreate(.cgPoint, &point) else { return }
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value)
    }

    private func setWindowSize(_ window: AXUIElement, _ size: CGSize) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value)
    }
}
