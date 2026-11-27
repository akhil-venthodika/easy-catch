//
//  SelectionMark.swift
//  EasyCatch
//
//  The selection circle (decision 18, Figma Selection Mark): an empty circle while the pointer is over a file, a filled
//  check once it is selected. Clicking it adds or removes the file without a modifier key.
//

import SwiftUI

struct SelectionMark: View {
    let isSelected: Bool
    /// In a selected list row the circle is white on the accent row; on a tile it is accent with a white check.
    var onAccent = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accent) private var accent

    var body: some View {
        ZStack {
            if !isSelected && !onAccent {
                // The white backing keeps the empty circle visible over a photo.
                Circle()
                    .fill(.white.opacity(SelectionMarkMetrics.backingOpacity))
                    .frame(width: SelectionMarkMetrics.diameter, height: SelectionMarkMetrics.diameter)
            }
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .symbolRenderingMode(.palette)
                .foregroundStyle(primary, secondary)
                .font(.system(size: SelectionMarkMetrics.symbolSize))
                .scaleEffect(isSelected || reduceMotion ? 1 : SelectionMarkMetrics.restingScale)
        }
        .frame(width: SelectionMarkMetrics.slot, height: SelectionMarkMetrics.slot)
        .shadow(
            color: .black.opacity(onAccent ? 0 : SelectionMarkMetrics.shadowOpacity),
            radius: SelectionMarkMetrics.shadowRadius, y: SelectionMarkMetrics.shadowOffset
        )
        .animation(reduceMotion ? nil : Motion.standard, value: isSelected)
        .accessibilityHidden(true)
    }

    private var primary: Color {
        if isSelected { return onAccent ? accent.fill : .white }
        return onAccent ? AccentStyle.onFill : .secondary
    }

    private var secondary: Color {
        if isSelected { return onAccent ? .white : accent.fill }
        return .clear
    }
}

/// A fade plus a small slide up: the selection bar coming and going (MOTION.md §2).
private struct Offset: ViewModifier {
    var y: CGFloat
    func body(content: Content) -> some View { content.offset(y: y) }
}

extension AnyTransition {
    static func slideUp(_ distance: CGFloat = 8) -> AnyTransition {
        .modifier(active: Offset(y: distance), identity: Offset(y: 0)).combined(with: .opacity)
    }
}
