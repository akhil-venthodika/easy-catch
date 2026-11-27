//
//  ScreenEdgeMargin.swift
//  EasyCatch
//
//  macOS puts the menu bar panel under its icon and, when it would run off the screen, pushes it flush against the
//  screen edge. SwiftUI's MenuBarExtra has no placement option, so this nudges the panel's window back inside
//  a margin each time it is shown or moved (Akhil, 2026-11-24: "give some space in the right side").
//

import AppKit
import SwiftUI

struct ScreenEdgeMargin: NSViewRepresentable {
    let margin: CGFloat
    /// The panel was hidden or closed: whatever sits over the files (the preview, the "open many" question) goes too.
    var onHidden: () -> Void = {}

    func makeNSView(context: Context) -> NSView { WindowWatcher(margin: margin) }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? WindowWatcher)?.onHidden = onHidden
    }
}

private final class WindowWatcher: NSView {
    private let margin: CGFloat
    private var observers: [NSObjectProtocol] = []

    var onHidden: () -> Void = {}

    init(margin: CGFloat) {
        self.margin = margin
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        guard let window else { return }
        let names = [
            NSWindow.didBecomeKeyNotification, NSWindow.didMoveNotification,
            NSWindow.didChangeOcclusionStateNotification,
        ]
        for name in names {
            observers.append(
                NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.keepClearOfEdges()
                        if name == NSWindow.didChangeOcclusionStateNotification,
                            let window = self.window, !window.occlusionState.contains(.visible)
                        {
                            self.onHidden()
                        }
                    }
                })
        }
        keepClearOfEdges()
    }

    private func keepClearOfEdges() {
        guard let window, let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        var origin = window.frame.origin
        let width = window.frame.width
        if window.frame.maxX > visible.maxX - margin { origin.x = visible.maxX - margin - width }
        if origin.x < visible.minX + margin { origin.x = visible.minX + margin }
        if origin != window.frame.origin { window.setFrameOrigin(origin) }
    }
}
