//
//  FileListView.swift
//  EasyCatch
//
//  List view (reference screen 2): column headers you click to sort, sections, rows 24 pt high with alternating
//  backgrounds, an icon, the name, a date and a size. The 20 pt slot before the icon holds the selection circle. HIG: "Click a column heading to sort, again to reverse".
//

import SwiftUI

enum RowMetrics {
    static let height: CGFloat = 24
    static let markSlot: CGFloat = 20
    static let icon: CGFloat = 18
    /// A photo in the list is 18 wide and 14 high (Figma List Icon).
    static let photoHeight: CGFloat = 14
    static let spacing: CGFloat = 2
    static let dateWidth: CGFloat = 84
    static let sizeWidth: CGFloat = 76
    static let horizontalPadding: CGFloat = 6
    static let headerHeight: CGFloat = 28
    /// Everything before the name: slot, icon and their gaps. The column headers start here too.
    static var nameInset: CGFloat { markSlot + spacing + icon + spacing }
}

struct FileListView: View {
    let sections: [CatalogSection]
    @Binding var sortKey: SortKey
    @Binding var sortOrder: SortOrder
    let now: Date
    let onClick: ClickHandler
    /// A click on empty space.
    let onEmptyClick: () -> Void

    @Environment(SelectionModel.self) private var selection

    private var dateKey: SortKey { sortKey == .dateModified ? .dateModified : .dateAdded }

    var body: some View {
        VStack(spacing: 0) {
            ColumnHeaders(sortKey: $sortKey, sortOrder: $sortOrder, dateKey: dateKey)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(sections) { section in
                            if let group = section.group {
                                SectionHeaderView(title: group.title, count: section.items.count)
                            }
                            ForEach(Array(section.items.enumerated()), id: \.element.id) { index, item in
                                FileRow(
                                    item: item, date: dateKey == .dateModified ? item.dateModified : item.dateAdded,
                                    isAlternate: index % 2 == 1, now: now, onClick: onClick
                                )
                                .id(item.url)
                            }
                        }
                    }
                    .padding(.horizontal, Space.s2)
                    .padding(.bottom, Space.s3)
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
}

private struct ColumnHeaders: View {
    @Binding var sortKey: SortKey
    @Binding var sortOrder: SortOrder
    let dateKey: SortKey

    var body: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: RowMetrics.nameInset)
            header(.name, alignment: .leading)
            header(dateKey, alignment: .leading).frame(width: RowMetrics.dateWidth)
            header(.size, alignment: .trailing).frame(width: RowMetrics.sizeWidth)
        }
        .padding(.horizontal, RowMetrics.horizontalPadding)
        .frame(height: RowMetrics.headerHeight)
        .overlay(alignment: .bottom) { Divider() }
        .padding(.horizontal, Space.s2)
    }

    private func header(_ key: SortKey, alignment: Alignment) -> some View {
        let isSorted = sortKey == key
        return Button {
            if isSorted {
                sortOrder = sortOrder == .ascending ? .descending : .ascending
            } else {
                sortKey = key
                sortOrder = key.defaultOrder
            }
        } label: {
            HStack(spacing: Space.s1) {
                Text(key.title)
                    .fontWeight(isSorted ? .semibold : .regular)
                if isSorted {
                    Image(systemName: sortOrder == .ascending ? "chevron.up" : "chevron.down")
                        .imageScale(.small)
                }
            }
            .font(.callout)
            .foregroundStyle(isSorted ? .primary : .secondary)
            .frame(maxWidth: .infinity, alignment: alignment)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Sort by \(key.title)")
        .accessibilityValue(isSorted ? sortOrder.title : "")
    }
}

private struct FileRow: View {
    let item: CatalogItem
    let date: Date
    let isAlternate: Bool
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
        // On an accent row everything is white; on the grey row of an inactive panel it stays dark.
        let onAccent = isSelected && activeState != .inactive
        HStack(spacing: RowMetrics.spacing) {
            SelectionMark(isSelected: isSelected, onAccent: onAccent)
                .opacity(isSelected || isHovered ? 1 : 0)
                .frame(width: RowMetrics.markSlot, height: RowMetrics.markSlot)
                .contentShape(.rect)
                .onTapGesture { selection.toggle(item.url) }
            RowIcon(item: item)
            Text(item.name)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, Space.s2)
            Text(ItemFormatting.listDate(date, now: now))
                .foregroundStyle(isSelected ? colors.text : .secondary)
                .lineLimit(1)
                .frame(width: RowMetrics.dateWidth, alignment: .leading)
            Text(ItemFormatting.size(item.size))
                .foregroundStyle(isSelected ? colors.text : .secondary)
                .lineLimit(1)
                .frame(width: RowMetrics.sizeWidth, alignment: .trailing)
        }
        .foregroundStyle(isSelected ? colors.text : .primary)
        .padding(.horizontal, RowMetrics.horizontalPadding)
        .frame(height: RowMetrics.height)
        .background(
            isSelected ? colors.fill : (isAlternate ? Surface.alternating : .clear),
            in: .rect(cornerRadius: Radius.item)
        )
        .keyboardFocusRing(for: item.url, cornerRadius: Radius.item)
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

/// The icon before a name: a small photo for images, an SF Symbol for everything else.
private struct RowIcon: View {
    let item: CatalogItem

    @Environment(ThumbnailStore.self) private var store
    @Environment(\.displayScale) private var displayScale
    @AppStorage(PrefKey.showPreviews) private var showPreviews = true
    @State private var loaded: CGImage?

    /// Asked for a bit larger than shown so the crop to 18 × 14 stays sharp.
    private let requestSide: CGFloat = 28
    private var key: ThumbnailKey { ThumbnailKey(item: item, side: requestSide, scale: displayScale) }

    var body: some View {
        Group {
            if ItemFormatting.showsPhotoInList(item) {
                photoOrSymbol
            } else {
                symbol
            }
        }
        .frame(width: RowMetrics.icon, height: RowMetrics.icon)
    }

    private var symbol: some View {
        Image(systemName: ItemFormatting.symbol(for: item))
    }

    @ViewBuilder private var photoOrSymbol: some View {
        // With Show previews off (Settings → View) an image row keeps its symbol like every other row.
        let photo = showPreviews ? (loaded ?? (store.cached(key) ?? nil)) : nil
        Group {
            if let photo {
                Image(decorative: photo, scale: displayScale)
                    .resizable()
                    .scaledToFill()
                    .frame(width: RowMetrics.icon, height: RowMetrics.photoHeight)
                    .clipShape(.rect(cornerRadius: Radius.listThumbnail))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.listThumbnail)
                            .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
                    }
            } else {
                symbol
            }
        }
        .task(id: showPreviews ? key : nil) {
            guard showPreviews else { return }
            loaded = await store.thumbnail(for: item, side: requestSide, scale: displayScale)
        }
    }
}
