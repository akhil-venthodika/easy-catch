//
//  OpenManyCard.swift
//  EasyCatch
//
//  "Open 25 files?" (decision 45, reference screen 8): a small card inside the panel over the same dimmed layer as the
//  preview, with Cancel and the default Open 25 Files. Return opens, Esc cancels (PanelView handles Esc).
//

import SwiftUI

struct OpenManyOverlay: View {
    let count: Int

    @Environment(OpenRequests.self) private var requests
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.black.opacity(Scrim.opacity(for: colorScheme)))
                .contentShape(.rect)
                .onTapGesture {}
                .accessibilityHidden(true)
            card
        }
        .accessibilityAddTraits(.isModal)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: ConfirmationMetrics.textGap) {
            Text("Open \(count) files?")
                .font(.title3.bold())
            Text("Each file opens in its own app.")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack(spacing: ConfirmationMetrics.buttonGap) {
                Spacer(minLength: 0)
                Button("Cancel") { requests.cancel() }
                    .buttonStyle(.bordered)
                Button("Open \(count) Files") { requests.confirm() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.top, Space.s2)
        }
        .padding(.top, ConfirmationMetrics.paddingTop)
        .padding(.horizontal, ConfirmationMetrics.paddingSide)
        .padding(.bottom, ConfirmationMetrics.paddingBottom)
        .frame(width: ConfirmationMetrics.width)
        .background(Surface.content, in: .rect(cornerRadius: ConfirmationMetrics.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: ConfirmationMetrics.cornerRadius)
                .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
        }
        .shadow(color: .black.opacity(PreviewMetrics.haloOpacity), radius: ConfirmationMetrics.haloRadius)
        .shadow(
            color: .black.opacity(ConfirmationMetrics.dropOpacity), radius: ConfirmationMetrics.dropRadius,
            y: ConfirmationMetrics.dropOffset
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Open \(count) files?")
    }
}
