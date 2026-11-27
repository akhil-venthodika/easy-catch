//
//  FoldersSettingsView.swift
//  EasyCatch
//
//  Settings → Folders (decision 48, Figma 75:3528, 75:3689 and 78:3761): the panel's folders in order. Add, remove,
//  rename in place, reorder by dragging or with Move Up and Move Down, and Locate… for a missing folder.
//  Remove asks nothing and never touches files.
//

import SwiftUI

struct FoldersSettingsView: View {
    @Environment(FolderStore.self) private var store
    @Environment(SelectionModel.self) private var fileSelection
    @State private var selected: Folder.ID?
    @State private var renaming: Folder.ID?
    @State private var draft = ""
    @State private var problem: String?
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsMetrics.introGap) {
            Text(
                "The panel shows these folders in this order. Drag a row to move it. Double-click a name to rename it."
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            Group {
                if store.folders.isEmpty { emptyState } else { list }
            }
            .background(Surface.alternating)
            .clipShape(RoundedRectangle(cornerRadius: Radius.group))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.group)
                    .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
            }
            if let problem {
                Text(problem)
                    .font(.caption)
                    .foregroundStyle(StatusColor.error)
            }
        }
        .padding(.top, SettingsMetrics.contentTop)
        .padding(.horizontal, SettingsMetrics.contentSide)
        .padding(.bottom, SettingsMetrics.contentBottom)
        // Clicking elsewhere while renaming saves, as in Finder.
        .onChange(of: fieldFocused) { _, focused in
            if !focused { commitRename() }
        }
        .onChange(of: store.folders.map(\.id)) { _, ids in
            if let selected, !ids.contains(selected) { self.selected = nil }
            if let renaming, !ids.contains(renaming) { self.renaming = nil }
        }
    }

    // MARK: List

    private var list: some View {
        VStack(spacing: 0) {
            List(selection: $selected) {
                ForEach(Array(store.folders.enumerated()), id: \.element.id) { index, folder in
                    row(folder, index: index)
                        .tag(folder.id)
                }
                .onMove { store.move(fromOffsets: $0, toOffset: $1) }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .contextMenu(forSelectionType: Folder.ID.self) { ids in
                menu(for: ids)
            } primaryAction: { ids in
                if ids.count == 1, let id = ids.first { startRename(id) }
            }
            Rectangle()
                .fill(Surface.separator)
                .frame(height: PanelMetrics.hairline)
            HStack(spacing: Space.s2) {
                Button("Add Folder…", action: addFolder)
                Button("Remove") { if let selected { remove(selected) } }
                    .disabled(store.folder(selected) == nil)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Space.s3)
            .padding(.vertical, Space.s2)
        }
    }

    private func row(_ folder: Folder, index: Int) -> some View {
        FolderSettingsRow(
            content: FolderRowContent(folder: folder, index: index, count: store.folders.count),
            isRenaming: renaming == folder.id,
            draft: $draft,
            fieldFocused: $fieldFocused,
            onCommit: commitRename,
            onCancel: { renaming = nil },
            onLocate: { locate(folder.id) },
            onMoveUp: { store.moveUp(folder.id) },
            onMoveDown: { store.moveDown(folder.id) })
    }

    /// Right-click menu (Figma 78:3761): Rename…, Move Up, Move Down, Remove; a missing folder also gets Locate….
    @ViewBuilder private func menu(for ids: Set<Folder.ID>) -> some View {
        if ids.count == 1, let id = ids.first, let index = store.folders.firstIndex(where: { $0.id == id }) {
            let content = FolderRowContent(folder: store.folders[index], index: index, count: store.folders.count)
            Button("Rename…") { startRename(id) }
            if content.showsLocate {
                Button("Locate…") { locate(id) }
            }
            Button("Move Up") { store.moveUp(id) }
                .disabled(!content.canMoveUp)
            Button("Move Down") { store.moveDown(id) }
                .disabled(!content.canMoveDown)
            Divider()
            Button("Remove") { remove(id) }
        }
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(spacing: 0) {
            Image(systemName: "folder")
                .font(.system(size: SettingsMetrics.emptySymbolSize))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("No folders yet")
                .font(.headline)
                .padding(.top, SettingsMetrics.emptyGap)
            Text("Add a folder to see its files in the panel.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, SettingsMetrics.emptyGap)
            Button("Add Folder…", action: addFolder)
                .keyboardShortcut(.defaultAction)
                .padding(.top, SettingsMetrics.emptyButtonTop)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Actions

    private func addFolder() {
        problem = nil
        guard let url = FolderPicker.chooseFolder() else { return }
        do {
            switch try store.add(url) {
            case .added(let id), .alreadyAdded(let id): selected = id
            }
        } catch {
            problem = String(localized: "Couldn't add \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }

    /// Forgets the folder (never touches its files) and drops its files from the selection, also while the panel is
    /// closed. Nothing is selected afterwards, so a second Remove can't take the next folder by mistake (decision 48).
    private func remove(_ id: Folder.ID) {
        if renaming == id { renaming = nil }
        store.remove(id)
        fileSelection.keepOnly(inFolders: store.folders.compactMap(\.url))
        selected = nil
    }

    private func locate(_ id: Folder.ID) {
        problem = nil
        guard let folder = store.folder(id), let url = FolderPicker.chooseNewLocation(for: folder) else { return }
        do {
            try store.relocate(id, to: url)
        } catch {
            problem = String(localized: "Couldn't use \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }

    // MARK: Renaming

    private func startRename(_ id: Folder.ID) {
        guard let folder = store.folder(id) else { return }
        // Another row is still being edited: save it first, so its text isn't lost or applied to this row.
        if renaming != nil && renaming != id { commitRename() }
        draft = folder.name
        selected = id
        renaming = id
    }

    /// Return, or focus leaving the field. An empty field or the folder's own name keeps no label (`FolderStore.rename`).
    private func commitRename() {
        guard let id = renaming else { return }
        renaming = nil
        store.rename(id, to: draft)
    }
}
