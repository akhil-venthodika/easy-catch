//
//  ProblemNotice.swift
//  EasyCatch
//
//  A short "Couldn't …" message with no button, the same capsule as the open-failure notice. For a problem the panel
//  has nowhere else to show: a folder picked in the sidebar that could not be added (the other three places that add a
//  folder have their own message). Spoken once when it appears.
//

import SwiftUI

struct ProblemNotice: View {
    let message: String

    var body: some View {
        HStack(spacing: Space.s2) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(StatusColor.warning)
                .accessibilityHidden(true)
            Text(message)
                .font(.callout)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, PanelMetrics.noticeLeading)
        .frame(height: PanelMetrics.noticeHeight)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement(children: .combine)
        .onChange(of: message, initial: true) {
            AccessibilityNotification.Announcement(message).post()
        }
    }
}
