//
//  FolderSidebar.swift
//  EasyCatch
//
//  Floating glass sidebar (decision 20): the folder list, then + Add Folder… and Settings at the foot.
//  Rows show a symbol and the name only, no counts. A folder that can't be found gets a warning triangle.
//

import SwiftUI

struct FolderSidebar: View {
    @Environment(FolderStore.self) private var store
    @Binding var selection: Folder.ID?
    let onAddFolder: () -> Void
    let onSettings: () -> Void

    var body: some View {
        List(selection: $selection) {
            Section("Folders") {
                ForEach(store.folders) { folder in
                    FolderRow(folder: folder)
                        .tag(folder.id)
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                    .padding(.horizontal, Space.s2)
                    .padding(.bottom, Space.s1)
                SidebarAction(title: "Add Folder…", systemImage: "plus", action: onAddFolder)
                SidebarAction(title: "Settings", systemImage: "gearshape", action: onSettings)
            }
            .padding(.horizontal, Space.s1)
            .padding(.bottom, Space.s2)
        }
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.sidebar))
    }
}

private struct FolderRow: View {
    let folder: Folder

    var body: some View {
        HStack(spacing: Space.s1) {
            Label(folder.name, systemImage: folder.symbol)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 0)
            if folder.status == .missing {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(StatusColor.warning)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            folder.status == .missing
                ? Text("\(folder.name), can't be found")
                : Text(folder.name))
    }
}

/// A sidebar-styled button for the actions at the foot of the sidebar.
private struct SidebarAction: View {
    let title: LocalizedStringKey
    let systemImage: String
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.s2)
                .frame(height: PanelMetrics.sidebarActionHeight)
                .background(
                    isHovered ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear),
                    in: .rect(cornerRadius: Radius.item)
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
