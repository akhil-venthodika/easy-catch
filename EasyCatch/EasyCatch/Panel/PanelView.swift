//
//  PanelView.swift
//  EasyCatch
//
//  The menu bar panel (decision 20): floating glass sidebar on the left, solid file area on the right.
//  Reference screens 1–5 in Figma.
//

import AppKit
import SwiftUI

struct PanelView: View {
    @Environment(FolderStore.self) private var store
    @Environment(Catalog.self) private var catalog
    @Environment(FolderNavigation.self) private var navigation
    @Environment(SelectionModel.self) private var fileSelection
    @Environment(PreviewModel.self) private var preview
    @Environment(OpenRequests.self) private var openRequests
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openSettings) private var openSettings
    @State private var selection: Folder.ID?
    /// Why the last Add Folder… in the sidebar failed, shown as a notice until the next thing the user does.
    @State private var addProblem: String?
    /// The list of folders that hold selected files, above the selection bar (decision 54).
    @State private var selectionListOpen = false
    @AppStorage(PrefKey.lastFolder) private var lastFolder = ""

    var body: some View {
        HStack(spacing: 0) {
            FolderSidebar(selection: $selection, onAddFolder: addFolder, onSettings: showSettings)
                .frame(width: PanelMetrics.sidebarWidth)
                .padding([.leading, .top, .bottom], PanelMetrics.sidebarInset)
            fileArea
                // A click anywhere else closes the list, as with a menu.
                .overlay {
                    if selectionListOpen && !fileSelection.isEmpty {
                        Color.clear.contentShape(.rect).onTapGesture { selectionListOpen = false }
                    }
                }
                .overlay(alignment: .bottom) {
                    if !fileSelection.isEmpty {
                        SelectionBar(listOpen: $selectionListOpen)
                            .padding(.horizontal, Space.s2)
                            .padding(.bottom, PanelMetrics.selectionBarBottom)
                            .transition(reduceMotion ? .opacity : .slideUp())
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    if selectionListOpen && !fileSelection.isEmpty {
                        SelectionPlacesList(places: selectionPlaces, symbol: placeSymbol, onGo: show)
                            .padding(.leading, Space.s2)
                            .padding(
                                .bottom,
                                PanelMetrics.selectionBarBottom + PanelMetrics.selectionBarHeight
                                    + PanelMetrics.selectionListGap
                            )
                            .transition(.opacity)
                    }
                }
                .animation(reduceMotion ? nil : Motion.quick, value: selectionListOpen)
                .animation(reduceMotion ? nil : Motion.standard, value: fileSelection.isEmpty)
                .overlay(alignment: .top) {
                    if let failure = openRequests.failure {
                        OpenFailureNotice(failure: failure, onShowInFinder: { showFailedInFinder(failure) })
                            .padding(.horizontal, Space.s2)
                            .padding(.top, PanelMetrics.noticeTop)
                            .transition(.opacity)
                    } else if let problem = addProblem {
                        ProblemNotice(message: problem)
                            .padding(.horizontal, Space.s2)
                            .padding(.top, PanelMetrics.noticeTop)
                            .transition(.opacity)
                    }
                }
                .animation(reduceMotion ? nil : Motion.quick, value: openRequests.failure)
                .animation(reduceMotion ? nil : Motion.quick, value: addProblem)
        }
        // The panel never changes size (decision 44): the preview and the "open many" question are cards over it.
        .frame(width: PanelMetrics.width, height: PanelMetrics.height)
        .background(Surface.content)
        .overlay {
            if let previewURL = preview.url {
                PreviewOverlay(url: previewURL)
                    .transition(.opacity)
            }
        }
        .overlay {
            if let files = openRequests.pending {
                OpenManyOverlay(count: files.count)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : Motion.quick, value: preview.isOpen)
        .animation(reduceMotion ? nil : Motion.quick, value: openRequests.isAsking)
        .background { keyboardShortcuts }
        .background {
            ScreenEdgeMargin(
                margin: PanelMetrics.screenEdgeMargin,
                onHidden: {
                    selectionListOpen = false
                    preview.close()
                    openRequests.cancel()
                    openRequests.dismissFailure()
                    addProblem = nil
                })
        }
        .onAppear {
            store.refresh()
            keepSelectionValid()
            validateTrails()
            // Folders can be changed behind our back: when one is renamed, moved or deleted, check them all again.
            catalog.onFolderLost = {
                store.refresh()
                validateTrails()
                syncCatalog()
                pruneSelection()
            }
            syncCatalog()
            catalog.rescanAll()
        }
        .onChange(of: store.folders) {
            syncCatalog()
            pruneSelection()
        }
        // Quick Look follows the selection, so stepping through files with the arrows steps the preview too.
        .onChange(of: fileSelection.selection) { _, new in
            preview.follow(new)
            openRequests.dismissFailure()
            addProblem = nil
            syncCatalog()  // the folder of every selected file is watched (decision 54)
        }
        // Going into a folder or back: list and watch the folder now shown.
        .onChange(of: navigation.trails) { syncCatalog() }
        // The notice sits in the file area, under the preview card: close the card so the message can be seen.
        .onChange(of: openRequests.failure) { _, new in
            if new != nil { preview.close() }
        }
        // A file that was deleted, renamed or moved away can't stay selected.
        .onChange(of: fileSelection.isEmpty) { _, isEmpty in
            if isEmpty { selectionListOpen = false }
        }
        .onChange(of: catalog.revision) {
            pruneSelection()
            validateTrails(onlyShown: true)
        }
        .onChange(of: store.folders.map(\.id)) {
            keepSelectionValid()
            navigation.keepOnly(Set(store.folders.map(\.id)))
        }
        .onChange(of: selection) { _, new in
            addProblem = nil
            if let new { lastFolder = new.uuidString }
            validateTrails(onlyShown: true)
            syncCatalog()
        }
    }

    // MARK: File area

    @ViewBuilder private var fileArea: some View {
        if store.folders.isEmpty {
            FileAreaColumn(title: String(localized: "Easy Catch")) { FirstRunView() }
        } else if let folder = store.folder(selection) {
            switch folder.status {
            case .missing:
                FileAreaColumn(title: folder.name) { FolderMissingView(folder: folder) }
            case .available:
                if let url = folder.url {
                    FolderContentView(folder: folder, url: url)
                }
            }
        }
    }

    // MARK: Actions

    private func addFolder() {
        guard let url = FolderPicker.chooseFolder() else { return }
        addProblem = nil
        do {
            switch try store.add(url) {
            case .added(let id), .alreadyAdded(let id): selection = id
            }
        } catch {
            // Said, not swallowed: Settings, the first-run screen and the missing-folder screen all say it too.
            addProblem = String(localized: "Couldn't add \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }

    /// Spike 2: activate first, or the Settings window opens behind the frontmost app.
    /// The panel closes as Settings opens: it sits above normal windows, so Settings would open behind it and a click
    /// there would close the panel anyway (Akhil's hand test, 2026-11-25). The panel window is held first, because after
    /// `openSettings()` the key window is Settings.
    private func showSettings() {
        let panel = NSApp.keyWindow
        NSApp.activate()
        openSettings()
        panel?.close()
    }

    /// Esc (INTERACTION §2): answers the "open many" question with Cancel, else closes the preview, then clears the
    /// selection, then closes the panel. The panel is the key window while it has focus.
    private func handleEscape() {
        if openRequests.isAsking {
            openRequests.cancel()
        } else if preview.isOpen {
            preview.close()
        } else if selectionListOpen {
            selectionListOpen = false
        } else if fileSelection.isEmpty {
            PanelWindow.close()
        } else {
            fileSelection.clear()
        }
    }

    /// "Show in Finder" in the "Couldn't open" notice: the files that didn't open, as the right-click menu does.
    private func showFailedInFinder(_ failure: OpenFailure) {
        FileActions.reveal(failure.failed)
        openRequests.dismissFailure()
        PanelWindow.close()
    }

    /// Drops selected files that are gone, or whose folder left the list.
    private func pruneSelection() {
        fileSelection.keepOnly(inFolders: store.folders.compactMap(\.url))
        fileSelection.prune { catalog.contains($0) == false }
        // A selected file's folder that was deleted or moved: the listing fails and the last good one is kept, so the
        // files would stay selected (found by the review, 2026-12-02).
        fileSelection.pruneFilesInMissingFolders(
            unreadable: { catalog.couldntRead($0) }, exists: { FileManager.default.fileExists(atPath: $0.path) })
    }

    /// The listed folders, the folder shown now and the folder of every selected file (`WatchedFolders`).
    private func syncCatalog() {
        let showing = store.folder(selection).flatMap { folder in
            folder.url.map { navigation.location(for: folder.id, root: $0) }
        }
        catalog.watch(
            WatchedFolders.make(
                listed: store.folders.compactMap(\.url), showing: showing, selected: fileSelection.urls))
    }

    // MARK: Where the selected files are

    /// One row per folder that holds selected files (`SelectionPlaces`).
    private var selectionPlaces: [SelectionPlace] {
        let listed = store.folders.compactMap { folder in
            folder.url.map { ListedFolder(id: folder.id, url: $0, name: folder.name) }
        }
        return SelectionPlaces.make(selected: fileSelection.urls, listed: listed)
    }

    /// The listed folder keeps its own symbol (Downloads, Desktop); the folders inside it get a plain folder.
    private func placeSymbol(_ place: SelectionPlace) -> String {
        place.path.isEmpty ? (store.folder(place.listed)?.symbol ?? "folder") : "folder"
    }

    /// A row takes the panel to that folder and keeps the selection.
    private func show(_ place: SelectionPlace) {
        guard let folder = store.folder(place.listed), let root = folder.url else { return }
        selection = place.listed
        navigation.show(place.folder, in: place.listed, root: root)
        validateTrails()
        selectionListOpen = false
    }

    /// A folder opened inside a listed one can be renamed, moved or deleted: go up to the nearest one still there.
    /// Every listed folder's trail, or only the one shown: on every listing only the one shown matters (the others are
    /// checked when they are shown), and each check asks the disk.
    private func validateTrails(onlyShown: Bool = false) {
        let ids = onlyShown ? (selection.map { [$0] } ?? []) : store.folders.map(\.id)
        navigation.validate(ids)
    }

    /// Keeps a folder selected: the one used last time if it is still in the list, otherwise the first.
    private func keepSelectionValid() {
        guard store.folder(selection) == nil else { return }
        let last = UUID(uuidString: lastFolder).flatMap { store.folder($0) }
        selection = (last ?? store.folders.first)?.id
    }

    /// ⌘, ⌘Q and Esc (INTERACTION §2, §4). The panel has no menu of its own, so the shortcuts live on invisible buttons.
    private var keyboardShortcuts: some View {
        ZStack {
            Button("Settings…", action: showSettings)
                .focusable(false)
                .keyboardShortcut(",", modifiers: .command)
            Button("Quit Easy Catch") { NSApp.terminate(nil) }
                .focusable(false)
                .keyboardShortcut("q", modifiers: .command)
            // Esc. `onExitCommand` needs a focused view, and nothing in the panel has focus; a button shortcut doesn't.
            Button("Close Panel", action: handleEscape)
                .focusable(false)
                .keyboardShortcut(.cancelAction)
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }
}
