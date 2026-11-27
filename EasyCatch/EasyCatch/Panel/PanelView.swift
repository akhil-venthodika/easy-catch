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
    @Environment(SelectionModel.self) private var fileSelection
    @Environment(PreviewModel.self) private var preview
    @Environment(OpenRequests.self) private var openRequests
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openSettings) private var openSettings
    @State private var selection: Folder.ID?
    /// Why the last Add Folder… in the sidebar failed, shown as a notice until the next thing the user does.
    @State private var addProblem: String?
    @AppStorage(PrefKey.lastFolder) private var lastFolder = ""

    var body: some View {
        HStack(spacing: 0) {
            FolderSidebar(selection: $selection, onAddFolder: addFolder, onSettings: showSettings)
                .frame(width: PanelMetrics.sidebarWidth)
                .padding([.leading, .top, .bottom], PanelMetrics.sidebarInset)
            fileArea
                .overlay(alignment: .bottom) {
                    if !fileSelection.isEmpty {
                        SelectionBar()
                            .padding(.horizontal, Space.s2)
                            .padding(.bottom, PanelMetrics.selectionBarBottom)
                            .transition(reduceMotion ? .opacity : .slideUp())
                    }
                }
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
                    preview.close()
                    openRequests.cancel()
                    openRequests.dismissFailure()
                    addProblem = nil
                })
        }
        .onAppear {
            store.refresh()
            keepSelectionValid()
            // Folders can be changed behind our back: when one is renamed, moved or deleted, check them all again.
            catalog.onFolderLost = {
                store.refresh()
                syncCatalog()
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
        }
        // The notice sits in the file area, under the preview card: close the card so the message can be seen.
        .onChange(of: openRequests.failure) { _, new in
            if new != nil { preview.close() }
        }
        // A file that was deleted, renamed or moved away can't stay selected.
        .onChange(of: catalog.revision) { pruneSelection() }
        .onChange(of: store.folders.map(\.id)) { keepSelectionValid() }
        .onChange(of: selection) { _, new in
            addProblem = nil
            if let new { lastFolder = new.uuidString }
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
    }

    private func syncCatalog() {
        catalog.watch(store.folders.compactMap(\.url))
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
