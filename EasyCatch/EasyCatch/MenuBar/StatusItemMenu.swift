//
//  StatusItemMenu.swift
//  EasyCatch
//
//  A right-click on the menu bar icon shows a small menu: Settings… and Quit Easy Catch (PLAN decision 53, spike 9).
//  SwiftUI's `MenuBarExtra` has no right-click hook, so an event monitor watches the mouse events sent to the app's own
//  windows. The icon is one of them: an `NSStatusBarWindow`. That class name and the way the event arrives are
//  undocumented behaviour, seen on macOS 26.7.3 (spike 9): re-check them on every macOS update.
//

import AppKit

/// Which clicks on which window open the menu. Pure, so it can be unit-tested.
enum StatusItemClick {
    /// The icon's window. Spike 9: right-clicks on the icon arrive on an `NSStatusBarWindow`.
    static func isStatusItemWindow(className: String) -> Bool {
        className.contains("StatusBarWindow")
    }

    /// A right-click, or a Control-click (the Mac's other way to ask for a context menu). Control together with ⌘, ⌥ or ⇧
    /// is not one: those clicks are left alone, and a plain left-click opens the panel.
    static func opensMenu(type: NSEvent.EventType, modifiers: NSEvent.ModifierFlags) -> Bool {
        switch type {
        case .rightMouseDown: true
        case .leftMouseDown: modifiers.contains(.control) && modifiers.isDisjoint(with: [.command, .option, .shift])
        default: false
        }
    }
}

@MainActor
final class StatusItemMenu: NSObject {
    static let shared = StatusItemMenu()

    private var monitor: Any?

    /// Starts watching. The monitor swallows a click that opens the menu, so the panel does not open with it.
    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .leftMouseDown]) { event in
            // The monitor runs on the main thread; `NSEvent` just isn't `Sendable`.
            nonisolated(unsafe) let unsafeEvent = event
            let swallow = MainActor.assumeIsolated { StatusItemMenu.shared.handle(unsafeEvent) }
            return swallow ? nil : event
        }
    }

    /// True when the event opened the menu and must not go any further.
    private func handle(_ event: NSEvent) -> Bool {
        guard StatusItemClick.opensMenu(type: event.type, modifiers: event.modifierFlags),
            let window = event.window,
            StatusItemClick.isStatusItemWindow(className: String(describing: type(of: window))),
            let view = window.contentView
        else { return false }
        NSMenu.popUpContextMenu(makeMenu(), with: event, for: view)
        return true
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        let settings = menu.addItem(
            withTitle: String(localized: "Settings…"), action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(.separator())
        let quit = menu.addItem(
            withTitle: String(localized: "Quit Easy Catch"), action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        return menu
    }

    @objc private func openSettings() { SettingsOpener.shared.open() }

    @objc private func quit() { NSApp.terminate(nil) }
}
