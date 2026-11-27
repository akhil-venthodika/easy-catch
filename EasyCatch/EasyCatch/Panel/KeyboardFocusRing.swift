//
//  KeyboardFocusRing.swift
//  EasyCatch
//
//  The ring around the tile or row that has keyboard focus. The file area turns SwiftUI's own focus effect off (one
//  big ring around the whole scroll view says nothing), so each tile and row draws its own when it is the one.
//

import SwiftUI

extension EnvironmentValues {
    /// The file that has keyboard focus, set by the file area while the keyboard is in use. `nil`: no ring.
    @Entry var keyboardFocus: URL?
}

extension View {
    /// Draws the focus ring when this tile or row is the file with keyboard focus.
    func keyboardFocusRing(for url: URL, cornerRadius: CGFloat) -> some View {
        modifier(KeyboardFocusRing(url: url, cornerRadius: cornerRadius))
    }
}

private struct KeyboardFocusRing: ViewModifier {
    let url: URL
    let cornerRadius: CGFloat

    @Environment(\.keyboardFocus) private var focused

    func body(content: Content) -> some View {
        content.overlay {
            if focused == url {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(FocusRing.color, lineWidth: FocusRing.width)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}
