//
//  SettingsOpener.swift
//  EasyCatch
//
//  Opens the Settings window from code that isn't a SwiftUI view (the menu bar icon's right-click menu).
//  Spike 9 (macOS 26.7.3): the AppKit route, `showSettingsWindow:`, is refused by SwiftUI ("Please use SettingsLink for
//  opening the Settings scene."). What works is the SwiftUI `openSettings` action. The panel's own views don't exist
//  until the panel is first shown, so a view hosted in a hidden window captures the action at launch.
//

import OSLog
import SwiftUI

private let log = Logger(subsystem: "com.akhilv.EasyCatch", category: "statusmenu")

@MainActor
final class SettingsOpener {
    static let shared = SettingsOpener()

    private var action: OpenSettingsAction?
    private var host: NSWindow?

    /// Hosts the capturing view once the app has finished launching. Call it from the app's `init`.
    func installAtLaunch() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didFinishLaunchingNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { SettingsOpener.shared.install() }
        }
    }

    private func install() {
        guard host == nil else { return }
        // Never shown and never able to take the keyboard: a borderless window can't become key.
        let window = NSWindow(
            contentRect: NSRect(x: -20_000, y: -20_000, width: 10, height: 10),
            styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: SettingsCapture())
        window.alphaValue = 0
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        // Keep it out of window pickers, Mission Control, the Window menu and VoiceOver (found by the review, 2026-12-01;
        // whether each of these takes effect is unverified).
        window.collectionBehavior = [.transient, .ignoresCycle, .stationary]
        window.sharingType = .none
        window.isExcludedFromWindowsMenu = true
        window.setAccessibilityElement(false)
        window.orderBack(nil)
        host = window
    }

    fileprivate func capture(_ action: OpenSettingsAction) {
        if self.action == nil { log.info("openSettings captured") }
        self.action = action
    }

    /// As the gear in the panel does (spike 2): activate first, or the window opens behind the frontmost app, and let
    /// the panel go, because it sits above normal windows and would cover Settings.
    func open() {
        guard let action else {
            log.error("openSettings was not captured, so Settings can't open")
            return
        }
        let panel = NSApp.windows.first {
            $0.isVisible && String(describing: type(of: $0)).contains("MenuBarExtraWindow")
        }
        NSApp.activate()
        action()
        panel?.close()
    }
}

/// Sits in the hidden window and hands over the `openSettings` action. `body` is where the capture happens: it runs as
/// soon as the view is hosted, before any click (spike 9).
private struct SettingsCapture: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let _ = SettingsOpener.shared.capture(openSettings)
        Color.clear.frame(width: 0, height: 0)
    }
}
