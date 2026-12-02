//
//  FileAreaHeader.swift
//  EasyCatch
//
//  The title row at the top of the file area (reference screens 1 and 2): the folder's name with its item count
//  under it, and on the right the sort menu and the grid/list toggle, both Liquid Glass at 36 pt (decision 20).
//

import SwiftUI

/// A column in the file area with its title row on top. Used by every state: files, first run, folder missing, empty.
/// The header is the folder's name and item count, or, inside a folder opened in the panel, the path (`PathHeader`).
struct FileAreaColumn<Header: View, Controls: View, Content: View>: View {
    let header: Header
    let controls: Controls
    let content: Content

    init(
        @ViewBuilder header: () -> Header, @ViewBuilder controls: () -> Controls, @ViewBuilder content: () -> Content
    ) {
        self.header = header()
        self.controls = controls()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                header
                Spacer(minLength: 0)
                controls
            }
            .padding(.leading, PanelMetrics.headerLeading)
            .padding(.trailing, PanelMetrics.headerTrailing)
            .frame(height: PanelMetrics.headerHeight)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.top, PanelMetrics.headerTop)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// The folder's name with its item count under it (reference screens 1 and 2).
struct FolderTitle: View {
    let title: String
    var subtitle: Text?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.middle)
            if let subtitle {
                subtitle
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

extension FileAreaColumn where Header == FolderTitle {
    init(
        title: String, subtitle: Text? = nil, @ViewBuilder controls: () -> Controls,
        @ViewBuilder content: () -> Content
    ) {
        self.init(header: { FolderTitle(title: title, subtitle: subtitle) }, controls: controls, content: content)
    }
}

extension FileAreaColumn where Header == FolderTitle, Controls == EmptyView {
    init(title: String, @ViewBuilder content: () -> Content) {
        self.init(title: title, subtitle: nil, controls: { EmptyView() }, content: content)
    }
}

/// The sort pop-up: what to sort by, and which way.
struct SortMenu: View {
    @Binding var key: SortKey
    @Binding var order: SortOrder

    var body: some View {
        Menu {
            Picker("Sort By", selection: $key) {
                ForEach(SortKey.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
            Picker("Order", selection: $order) {
                ForEach([SortOrder.ascending, .descending]) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
        } label: {
            // One Text with the symbol inside it: a Menu label is split into icon and title and the icon goes first.
            Text("\(key.title) \(Image(systemName: "chevron.up.chevron.down"))")
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.glass)
        .controlSize(.extraLarge)
        .fixedSize()
        .accessibilityLabel("Sort")
        .accessibilityValue("\(key.title), \(order.title)")
    }
}

/// Grid or list.
struct ViewModeToggle: View {
    @Binding var mode: ViewMode

    var body: some View {
        Picker("View", selection: $mode) {
            ForEach(ViewMode.allCases) { mode in
                Image(systemName: mode.symbol)
                    .accessibilityLabel(mode.title)
                    .tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.extraLarge)
        .fixedSize()
    }
}
