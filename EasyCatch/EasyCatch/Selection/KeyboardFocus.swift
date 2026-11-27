//
//  KeyboardFocus.swift
//  EasyCatch
//
//  Which file carries the keyboard focus ring (INTERACTION §4). Pure logic, so it can be tested.
//

import Foundation

nonisolated enum KeyboardFocus {
    /// The file to draw the ring on, or `nil` for none.
    /// - Parameters:
    ///   - focus: the file the arrow keys move from (`Selection.focus`).
    ///   - visible: the files on screen, in order.
    ///   - isShown: the files hold keyboard focus and the keyboard, not the mouse, was used last.
    /// With no cursor on screen the ring goes on the first file: the one an arrow key would start from.
    static func target(focus: URL?, visible: [URL], isShown: Bool) -> URL? {
        guard isShown, !visible.isEmpty else { return nil }
        if let focus, visible.contains(focus) { return focus }
        return visible.first
    }
}
