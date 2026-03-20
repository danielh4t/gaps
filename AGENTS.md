# AlmostMaximize Agent Guide

## Project Overview
- Native macOS menu bar utility built with SwiftUI and AppKit.
- Xcode project: `AlmostMaximize.xcodeproj`
- App sources live in `AlmostMaximize/`.
- No test target currently exists.

## Structure
- `AlmostMaximize/AlmostMaximizeApp.swift`: app entry point and accessibility/setup flow.
- `AlmostMaximize/SettingsView.swift`: settings UI for shortcut, launch-at-login, menu bar visibility, and margin.
- `AlmostMaximize/StatusBarController.swift`: menu bar item and settings window behavior.
- `AlmostMaximize/ShortcutManager.swift`: persisted shortcut model and formatting.
- `AlmostMaximize/WindowManager.swift`: accessibility-based focused-window resize/reposition logic.

## Build And Run
- Open in Xcode: `open AlmostMaximize.xcodeproj`
- Build from CLI: `xcodebuild -project AlmostMaximize.xcodeproj -scheme AlmostMaximize -configuration Debug build`
- There is no package manager setup and no dependency installation step.

## Platform Notes
- Requires macOS accessibility permissions to control other app windows.
- The project deployment target is macOS 14.0.
- Window positioning logic uses Accessibility APIs and screen coordinate conversion, so preserve existing coordinate-system assumptions when editing resize behavior.

## Editing Guidance
- Keep changes minimal and localized; this is a small single-target app.
- Match existing Swift style: simple types, shared singletons where already established, and no unnecessary abstractions.
- Prefer updating existing files over introducing new layers or managers unless the task clearly requires it.
- Preserve current `UserDefaults` keys unless a migration path is added.
- When changing shortcut or status bar behavior, verify interactions across `AlmostMaximizeApp.swift`, `ShortcutManager.swift`, and `StatusBarController.swift`.

## Validation
- Prefer targeted validation with `xcodebuild` for the `AlmostMaximize` scheme.
- If adding tests later, place them in a dedicated test target instead of mixing test code into app sources.

## Repository Hygiene
- Keep generated Xcode/macOS artifacts out of git.
- Existing `.gitignore` already excludes `build/`, `DerivedData/`, `.DS_Store`, and user workspace state; update it only if new generated files are introduced.
