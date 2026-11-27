//
//  OpenFailureNotice.swift
//  EasyCatch
//
//  "Couldn't open …" with a way on: Show in Finder for the files that didn't open. A glass capsule like the selection
//  bar, so it follows Reduce Transparency by itself. Spoken once when it appears.
//

import SwiftUI

struct OpenFailureNotice: View {
    let failure: OpenFailure
    let onShowInFinder: () -> Void

    var body: some View {
        HStack(spacing: Space.s2) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(StatusColor.warning)
                .accessibilityHidden(true)
            Text(failure.message)
                .font(.callout)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer(minLength: 0)

            Button("Show in Finder", action: onShowInFinder)
                .buttonStyle(.glass)
                .controlSize(.extraLarge)
        }
        .padding(.leading, PanelMetrics.noticeLeading)
        .padding(.trailing, PanelMetrics.noticeTrailing)
        .frame(height: PanelMetrics.noticeHeight)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement(children: .contain)
        .onChange(of: failure, initial: true) {
            AccessibilityNotification.Announcement(failure.message).post()
        }
    }
}
