//
//  SelectionBar.swift
//  EasyCatch
//
//  The floating Liquid Glass bar (reference screens 1 and 2, decision 22): how many files are selected, and the ways to
//  use them without dragging: Share…, Copy, Clear. It shows only while something is selected.
//

import SwiftUI

struct SelectionBar: View {
    @Environment(SelectionModel.self) private var selection
    @Environment(\.accent) private var accent

    var body: some View {
        let title = SelectionSummary.title(count: selection.count, folders: selection.selection.folderCount)
        HStack(spacing: Space.s2) {
            HStack(spacing: PanelMetrics.selectionBarIconGap) {
                Image(systemName: "checkmark.circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, accent.fill)
                Text(title)
                    .font(.callout)
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            HStack(spacing: Space.s1) {
                ShareLink(items: selection.urls) { Text("Share…") }
                Button("Copy") { Clipboard.copy(selection.urls) }
                Button("Clear") { selection.clear() }
            }
            .buttonStyle(.glass)
            .controlSize(.extraLarge)
        }
        .padding(.leading, PanelMetrics.selectionBarLeading)
        .padding(.trailing, PanelMetrics.selectionBarTrailing)
        .frame(height: PanelMetrics.selectionBarHeight)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Selection")
    }
}
