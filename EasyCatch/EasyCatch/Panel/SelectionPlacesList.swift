//
//  SelectionPlacesList.swift
//  EasyCatch
//
//  Where the selected files are (decision 54, Figma "Selection list"): the list that opens above the selection bar,
//  one row per folder that holds selected files, with its name, its path from the listed folder and how many are
//  selected there. A row takes the panel to that folder. It is a card inside the panel, not a popover: a second window
//  would close the menu bar panel (decision 44).
//

import SwiftUI

struct SelectionPlacesList: View {
    let places: [SelectionPlace]
    /// The SF Symbol of a row: the listed folder's own, a plain folder for the folders inside it.
    let symbol: (SelectionPlace) -> String
    let onGo: (SelectionPlace) -> Void

    @State private var hovered: SelectionPlace.ID?

    var body: some View {
        let shown = min(places.count, PanelMetrics.selectionListMaxRows)
        ScrollView {
            VStack(spacing: 0) {
                ForEach(places) { place in
                    Button {
                        onGo(place)
                    } label: {
                        row(place)
                    }
                    .buttonStyle(.plain)
                    .onHover { inside in
                        if inside { hovered = place.id } else if hovered == place.id { hovered = nil }
                    }
                    .accessibilityLabel(label(place))
                    .accessibilityHint(Text("Goes to this folder"))
                }
            }
            .padding(.vertical, PanelMetrics.selectionListPadding)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(
            width: PanelMetrics.selectionListWidth,
            height: CGFloat(shown) * PanelMetrics.selectionListRow + PanelMetrics.selectionListPadding * 2
        )
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.sidebar))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Where the selected files are")
    }

    private func row(_ place: SelectionPlace) -> some View {
        HStack(spacing: Space.s2) {
            Image(systemName: symbol(place))
                .frame(width: Space.s5)
            VStack(alignment: .leading, spacing: PanelMetrics.selectionListTextGap) {
                Text(place.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                if !place.path.isEmpty {
                    Text(place.path.joined(separator: " › "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer(minLength: Space.s2)
            Text(place.count, format: .number)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, PanelMetrics.headerLeading - Space.s2)
        .frame(height: PanelMetrics.selectionListRow)
        .background(
            hovered == place.id ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear),
            in: .rect(cornerRadius: Radius.item)
        )
        .padding(.horizontal, Space.s2)
        .contentShape(.rect)
    }

    private func label(_ place: SelectionPlace) -> Text {
        if place.path.isEmpty {
            Text("\(place.name), \(place.count) selected")
        } else {
            Text("\(place.name), in \(place.path.joined(separator: ", ")), \(place.count) selected")
        }
    }
}
