//
//  FileGridView.swift
//  EasyCatch
//
//  Grid view (reference screen 1): sections under Today · Yesterday · Previous 7 Days · Earlier, tiles 96 pt wide
//  with the file's picture in a 76 pt well and its name under it.
//  The picture is the file's real preview, or its macOS icon. Clicking selects; the circle at a tile's corner adds.
//

import AppKit
import SwiftUI

/// What a click on a file passes up: the file and the modifier keys that were down.
typealias ClickHandler = (CatalogItem, NSEvent.ModifierFlags) -> Void

struct FileGridView: View {
    let sections: [CatalogSection]
    let sort: CatalogSort
    let now: Date
    let onClick: ClickHandler
    /// A click on empty space.
    let onEmptyClick: () -> Void

    @Environment(SelectionModel.self) private var selection

    private let columns = Array(
        repeating: GridItem(.fixed(TileMetrics.width), spacing: TileMetrics.gap), count: TileMetrics.columns)

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Space.s1) {
                    ForEach(sections) { section in
                        if let group = section.group {
                            SectionHeaderView(title: group.title, count: section.items.count)
                        }
                        LazyVGrid(columns: columns, alignment: .leading, spacing: Space.s1 + 2) {
                            ForEach(section.items) { item in
                                FileTile(
                                    item: item, date: sort.key == .dateModified ? item.dateModified : item.dateAdded,
                                    now: now, onClick: onClick
                                )
                                .id(item.url)
                            }
                        }
                        .padding(.bottom, Space.s1)
                    }
                }
                .padding(.horizontal, Space.s2)
                .padding(.bottom, Space.s3)
                // Empty space around the tiles: a click there clears this folder's selection.
                .background {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture(perform: onEmptyClick)
                }
            }
            .onChange(of: selection.reveal) { _, url in
                if let url { proxy.scrollTo(url) }
            }
        }
    }
}

struct FileTile: View {
    let item: CatalogItem
    let date: Date
    let now: Date
    let onClick: ClickHandler

    @Environment(SelectionModel.self) private var selection
    @Environment(\.controlActiveState) private var activeState
    @Environment(\.accent) private var accent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    var body: some View {
        let isSelected = selection.isSelected(item.url)
        let colors = SelectionColors(isActive: activeState != .inactive, accent: accent)
        VStack(spacing: Space.s1) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: Radius.tile)
                    .fill(isSelected ? SelectionColors.well : .clear)
                TilePicture(item: item)
                SelectionMark(isSelected: isSelected)
                    .padding(TileMetrics.markInset)
                    .opacity(isSelected || isHovered ? 1 : 0)
                    .contentShape(.rect)
                    .onTapGesture { selection.toggle(item.url) }
            }
            .frame(width: TileMetrics.well, height: TileMetrics.well)

            Text(item.name)
                .font(.callout)
                .foregroundStyle(isSelected ? colors.text : .primary)
                .lineLimit(2)
                .truncationMode(.middle)
                .multilineTextAlignment(.center)
                .frame(width: TileMetrics.nameWidth)
                .padding(.horizontal, TileMetrics.namePillHorizontal)
                .padding(.vertical, TileMetrics.namePillVertical)
                .background(isSelected ? colors.fill : .clear, in: .rect(cornerRadius: Radius.pill))
        }
        .padding(.vertical, TileMetrics.verticalPadding)
        .frame(width: TileMetrics.width)
        .keyboardFocusRing(for: item.url, cornerRadius: Radius.tile)
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .onTapGesture { onClick(item, NSEvent.modifierFlags) }
        .fileOpening(item)
        // The drag carries the whole selection (decision 47).
        .fileDrag(item)
        .animation(reduceMotion ? nil : Motion.quick, value: isHovered)
        .animation(reduceMotion ? nil : Motion.standard, value: isSelected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ItemFormatting.accessibilityLabel(for: item, date: date, now: now))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(named: isSelected ? "Deselect" : "Select") { selection.toggle(item.url) }
    }
}

/// "Today ........ 2": a section's name and how many files are in it.
struct SectionHeaderView: View {
    let title: String
    let count: Int

    var body: some View {
        HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text(count, format: .number)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, Space.s3)
        .padding(.top, Space.s3)
        .padding(.bottom, Space.s1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(title), \(count) items"))
        .accessibilityAddTraits(.isHeader)
    }
}

/// The picture in a tile's 76 pt well: the file's real preview when the system can make one, otherwise its macOS icon.
/// The icon shows first and the preview replaces it when it arrives, so a tile is never empty.
struct TilePicture: View {
    let item: CatalogItem

    @Environment(ThumbnailStore.self) private var store
    @Environment(\.displayScale) private var displayScale
    @AppStorage(PrefKey.showPreviews) private var showPreviews = true
    @State private var loaded: CGImage?

    private var key: ThumbnailKey { ThumbnailKey(item: item, side: TileMetrics.picture, scale: displayScale) }

    var body: some View {
        // A preview that is already kept shows at once, so scrolling back never flashes the icon.
        // With Show previews off (Settings → View) every tile keeps its macOS icon.
        let preview = showPreviews ? (loaded ?? (store.cached(key) ?? nil)) : nil
        ZStack {
            if let preview {
                Image(decorative: preview, scale: displayScale)
                    .interpolation(.high)
                    .clipShape(.rect(cornerRadius: Radius.thumbnail))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.thumbnail)
                            .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
                    }
                    .shadow(
                        color: .black.opacity(ThumbnailShadow.opacity), radius: ThumbnailShadow.radius,
                        y: ThumbnailShadow.offset)
            } else {
                Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                    .resizable()
                    .scaledToFit()
                    .frame(width: TileMetrics.picture, height: TileMetrics.picture)
            }
        }
        .frame(width: TileMetrics.well, height: TileMetrics.well)
        // Only tiles on screen run this: the grid creates tiles as they scroll into view and drops them after.
        // The task restarts when the switch changes, so turning previews on loads them and off stops asking.
        .task(id: showPreviews ? key : nil) {
            guard showPreviews else { return }
            loaded = await store.thumbnail(for: item, side: TileMetrics.picture, scale: displayScale)
        }
    }
}
