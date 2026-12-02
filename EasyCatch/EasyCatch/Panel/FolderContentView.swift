//
//  FolderContentView.swift
//  EasyCatch
//
//  The file area for a folder that can be read: title and count, the sort menu and view toggle, and the files as a
//  grid or a list. States (DESIGN_LANGUAGE §8): loading, empty folder, and the two views.
//  It also turns clicks and keys into selection changes, because only it knows what is on screen and in which order.
//

import AppKit
import SwiftUI

struct FolderContentView: View {
    let folder: Folder
    let url: URL

    @Environment(Catalog.self) private var catalog
    @Environment(FolderNavigation.self) private var navigation
    @Environment(SelectionModel.self) private var selection
    @Environment(PreviewModel.self) private var preview
    @Environment(OpenRequests.self) private var openRequests
    @Environment(ThumbnailStore.self) private var thumbnails
    @Environment(\.displayScale) private var displayScale
    @AppStorage(PrefKey.viewMode) private var viewMode = ViewMode.grid
    @AppStorage(PrefKey.sortKey) private var sortKey = SortKey.dateAdded
    @AppStorage(PrefKey.sortOrder) private var sortOrder = SortOrder.descending
    @AppStorage(PrefKey.groupByDate) private var groupByDate = true
    @FocusState private var filesHaveFocus: Bool
    @State private var modality = InputModality()

    var body: some View {
        let isLoaded = catalog.hasLoaded(location)
        let items = catalog.items(in: location)
        // The last listing failed: say so, and don't show files that can't be opened or dragged right now. The catalog
        // keeps the earlier listing, so a selection in this folder survives and the files return when it can be read.
        let unreadable = catalog.couldntRead(location)
        let showsFiles = isLoaded && !unreadable && !items.isEmpty

        let count = isLoaded && !unreadable ? Text("^[\(items.count) item](inflect: true)") : nil

        FileAreaColumn(
            header: {
                // At the top of a listed folder: its name. Inside a folder opened in the panel: the path (decision 54).
                if navigation.depth(for: folder.id) == 0 {
                    FolderTitle(title: folder.name, subtitle: count)
                } else {
                    PathHeader(folder: folder, count: count)
                }
            },
            controls: {
                if showsFiles {
                    SortMenu(key: $sortKey, order: $sortOrder)
                    ViewModeToggle(mode: $viewMode)
                }
            },
            content: {
                if !isLoaded {
                    ProgressView()
                        .controlSize(.small)
                        .padding(.bottom, PanelMetrics.emptyStateBottomInset)
                } else if unreadable {
                    emptyMessage(Text("Can't read \(title)."))
                } else if items.isEmpty {
                    emptyMessage(Text("Nothing in \(title) yet."))
                } else {
                    files(items)
                }
            }
        )
        .background { enclosingFolderShortcut }
    }

    // MARK: Where we are

    /// The folder shown: the listed folder, or a folder opened inside it (decision 54).
    private var location: URL { navigation.location(for: folder.id, root: url) }

    /// Its name, for the messages in the empty and unreadable states.
    private var title: String {
        navigation.depth(for: folder.id) == 0 ? folder.name : location.lastPathComponent
    }

    private func enter(_ target: URL) {
        navigation.enter(target, in: folder.id, root: url)
    }

    /// ⌘↑ goes up one level. It works in every state, an empty folder too, where nothing else could take you back.
    private var enclosingFolderShortcut: some View {
        Button("Enclosing Folder") { navigation.up(in: folder.id) }
            .focusable(false)
            .keyboardShortcut(.upArrow, modifiers: .command)
            .disabled(navigation.depth(for: folder.id) == 0)
            .opacity(0)
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
    }

    private func emptyMessage(_ message: Text) -> some View {
        message
            .font(.callout)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.bottom, PanelMetrics.emptyStateBottomInset)
    }

    // MARK: Files

    @ViewBuilder private func files(_ items: [CatalogItem]) -> some View {
        let sort = CatalogSort(key: sortKey, order: sortOrder)
        let now = Date.now
        let sections = CatalogSections.make(items: items, sort: sort, groupByDate: groupByDate, now: now)
        let shown = sections.flatMap(\.items)
        let visible = shown.map(\.url)
        let rows = layoutRows(sections)

        Group {
            switch viewMode {
            case .grid:
                FileGridView(
                    sections: sections, sort: sort, now: now,
                    onClick: { click($0, $1, visible: visible) }, onEmptyClick: { clearHere(visible) })
            case .list:
                FileListView(
                    sections: sections, sortKey: $sortKey, sortOrder: $sortOrder, now: now,
                    onClick: { click($0, $1, visible: visible) }, onEmptyClick: { clearHere(visible) })
            }
        }
        // The focus ring shows for the keyboard only: the files hold focus and a key was pressed after the last click.
        .environment(
            \.keyboardFocus,
            KeyboardFocus.target(
                focus: selection.selection.focus, visible: visible, isShown: filesHaveFocus && modality.isKeyboard)
        )
        // Drag (INTERACTION §5, decision 47): each tile and row starts it with `fileDrag`. The stack shows the first
        // selected files, also from other folders, so their previews are asked for as the selection changes.
        .task(id: Array(selection.urls.prefix(DragStack.maxPictures))) {
            await DragPictures.prefetch(selection.urls, catalog: catalog, store: thumbnails, scale: displayScale)
        }
        // The selection bar floats over the bottom: leave room so the last row can still be scrolled clear of it.
        .contentMargins(.bottom, selection.isEmpty ? 0 : PanelMetrics.selectionBarClearance, for: .scrollContent)
        .animation(Motion.standard, value: selection.isEmpty)
        // Keys. The files hold keyboard focus so the arrow keys move between files and not between sidebar rows.
        .focusable()
        .focused($filesHaveFocus)
        .focusEffectDisabled()
        .onKeyPress(phases: [.down, .repeat]) { press in
            handle(press, rows: rows, visible: visible, shown: shown)
        }
        .onAppear {
            filesHaveFocus = true
            modality.start()
        }
        .onDisappear { modality.stop() }
        .environment(\.folderEntry, FolderEntry(id: folder.id, root: url))
        .background { shortcuts(visible: visible, shown: shown) }
    }

    /// The files as the keyboard sees them: rows of tiles in the grid (they restart in every date group), one file per
    /// row in the list.
    private func layoutRows(_ sections: [CatalogSection]) -> [[URL]] {
        switch viewMode {
        case .grid:
            sections.flatMap { Navigation.rows(of: $0.items.map(\.url), columns: TileMetrics.columns) }
        case .list:
            sections.flatMap { $0.items.map { [$0.url] } }
        }
    }

    // MARK: Mouse

    private func click(_ item: CatalogItem, _ modifiers: NSEvent.ModifierFlags, visible: [URL]) {
        // A double-click on a folder goes in and gives back the selection you had (decision 54), also with ⌘ or ⇧: the
        // folder you only went through must not stay selected (Akhil's hand test, 2026-12-02). Its first click acts
        // as usual, after remembering the selection; its second click changes nothing.
        if item.isFolder {
            if (NSApp.currentEvent?.clickCount ?? 1) >= 2 {
                filesHaveFocus = true
                return
            }
            selection.rememberBeforeFolderClick(item.url)
        }
        if modifiers.contains(.command) {
            selection.toggle(item.url)
        } else if modifiers.contains(.shift) {
            selection.extend(to: item.url, in: visible)
        } else {
            selection.click(item.url)
        }
        filesHaveFocus = true
    }

    private func clearHere(_ visible: [URL]) {
        selection.clear(visible: visible)
        filesHaveFocus = true
    }

    // MARK: Keyboard

    private func handle(_ press: KeyPress, rows: [[URL]], visible: [URL], shown: [CatalogItem]) -> KeyPress.Result {
        // ⌘ and ⌃ combinations belong to the shortcuts and to the system.
        if press.modifiers.contains(.command) || press.modifiers.contains(.control) { return .ignored }

        // "Open 25 files?" is showing: only Return (Open) and Esc (Cancel) count, and the card's own shortcuts take those.
        if openRequests.isAsking { return .handled }

        let direction: Direction? =
            switch press.key {
            case .leftArrow: .left
            case .rightArrow: .right
            case .upArrow: .up
            case .downArrow: .down
            default: nil
            }
        if let direction {
            // Card open with several files selected: the arrows step through the selection, not the folder (decision 44).
            // With one file selected they move to the next or previous file as usual and the card follows.
            if preview.isOpen, selection.count > 1, !press.modifiers.contains(.shift) {
                preview.step(direction == .left || direction == .up ? -1 : 1, in: selection.urls)
                return .handled
            }
            selection.move(
                direction, extend: press.modifiers.contains(.shift), rows: rows, visible: visible,
                isList: viewMode == .list)
            return .handled
        }

        // Space: Quick Look on the selection (Finder). It opens in the panel, or closes if it is already open.
        if press.key == .space {
            preview.toggle(selection.selection)
            return .handled
        }

        // Return goes into the selected folder, as ⌘↓ does (decision 54); nothing else about Return changes.
        if press.key == .return, press.modifiers.isEmpty,
            let target = FolderOpening.target(selected: selection.urls, items: shown)
        {
            enter(target)
            return .handled
        }

        // Letters jump to the first file starting with them (Finder).
        let letters = press.characters
        if !letters.isEmpty, letters.unicodeScalars.allSatisfy({ CharacterSet.alphanumerics.contains($0) }) {
            selection.type(letters, in: shown)
            return .handled
        }
        return .ignored
    }

    /// ⌘A, ⌘C, ⌘O, ⌘1 and ⌘2. The panel has no menu bar, so the shortcuts sit on invisible buttons (as ⌘, and Esc do).
    private func shortcuts(visible: [URL], shown: [CatalogItem]) -> some View {
        ZStack {
            Button("Select All") { selection.selectAll(visible) }
                .focusable(false)
                .keyboardShortcut("a", modifiers: .command)
            Button("Copy") { Clipboard.copy(selection.urls) }
                .focusable(false)
                .keyboardShortcut("c", modifiers: .command)
                .disabled(selection.isEmpty)
            Button("Open") { openRequests.request(selection.urls) }
                .focusable(false)
                .keyboardShortcut("o", modifiers: .command)
                .disabled(selection.isEmpty)
            Button("Open Folder") {
                if let target = FolderOpening.target(selected: selection.urls, items: shown) { enter(target) }
            }
            .focusable(false)
            .keyboardShortcut(.downArrow, modifiers: .command)
            Button("as Grid") { viewMode = .grid }
                .focusable(false)
                .keyboardShortcut("1", modifiers: .command)
            Button("as List") { viewMode = .list }
                .focusable(false)
                .keyboardShortcut("2", modifiers: .command)
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }
}
