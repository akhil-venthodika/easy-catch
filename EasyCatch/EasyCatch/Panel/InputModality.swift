//
//  InputModality.swift
//  EasyCatch
//
//  Whether the last input was the keyboard or the mouse, so the focus ring shows for the keyboard only (like the web's
//  :focus-visible). A key press switches it on, a click switches it off.
//

import AppKit
import Observation

@MainActor @Observable
final class InputModality {
    private(set) var isKeyboard = false

    func keyPressed() { isKeyboard = true }
    func mouseClicked() { isKeyboard = false }
    /// Esc dismisses: it clears the selection or closes a card, and the ring goes with it until the next key.
    func escapePressed() { isKeyboard = false }

    /// Whether a key's characters (ignoring modifiers) are Esc.
    static func isEscape(_ characters: String?) -> Bool { characters == "\u{1B}" }

    @ObservationIgnored private var monitor: Any?

    /// Starts watching this app's key presses and clicks. Safe to call twice.
    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [
            .keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown,
        ]) {
            [weak self] event in
            MainActor.assumeIsolated {
                if event.type != .keyDown {
                    self?.mouseClicked()
                } else if Self.isEscape(event.charactersIgnoringModifiers) {
                    self?.escapePressed()
                } else {
                    self?.keyPressed()
                }
            }
            return event
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
