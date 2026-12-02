//
//  FileContextMenu.swift
//  EasyCatch
//
//  Right-click on a file (INTERACTION §6): Open · Quick Look · Show in Finder · Copy · Share…
//  It acts on the whole selection if the file is part of it, otherwise on that file alone (Finder's rule).
//

import SwiftUI

/// Which listed folder the file area belongs to, so a folder opened in it goes into that listed folder's trail
/// (decision 54). A plain value, not a closure: SwiftUI can compare it.
struct FolderEntry: Equatable {
    let id: Folder.ID
    let root: URL
}

extension EnvironmentValues {
    /// Set by the file area; `nil` where folders can't be entered.
    @Entry var folderEntry: FolderEntry?
}

struct FileContextMenu: View {
    let item: CatalogItem

    @Environment(SelectionModel.self) private var selection
    @Environment(PreviewModel.self) private var preview
    @Environment(OpenRequests.self) private var openRequests
    @Environment(FolderNavigation.self) private var navigation
    @Environment(\.folderEntry) private var folderEntry

    var body: some View {
        let targets = ActionTargets.resolve(clicked: item.url, selected: selection.urls)
        if item.isFolder, let entry = folderEntry {
            // A folder opens inside the panel; the old way, Finder, is one click away (decision 54).
            Button("Open") { navigation.enter(item.url, in: entry.id, root: entry.root) }
            Button("Open in Finder") { openRequests.request(targets) }
        } else {
            Button("Open") { openRequests.request(targets) }
        }
        Button("Quick Look") { preview.show(item.url) }
        Button("Show in Finder") {
            FileActions.reveal(targets)
            PanelWindow.close()
        }
        Divider()
        Button("Copy") { Clipboard.copy(targets) }
        ShareLink(items: targets) { Text("Share…") }
    }
}

extension View {
    /// Double-click opens the file (INTERACTION §6); right-click shows the menu. Both act on the selection when the file
    /// is in it. The first click of a double-click has already selected the file, so it opens just that file.
    func fileOpening(_ item: CatalogItem) -> some View {
        modifier(FileOpening(item: item))
    }
}

private struct FileOpening: ViewModifier {
    let item: CatalogItem
    @Environment(SelectionModel.self) private var selection
    @Environment(OpenRequests.self) private var openRequests
    @Environment(FolderNavigation.self) private var navigation
    @Environment(\.folderEntry) private var folderEntry

    func body(content: Content) -> some View {
        content
            // Simultaneous, so the single click still selects at once instead of waiting to see whether a second comes.
            .simultaneousGesture(
                TapGesture(count: 2).onEnded {
                    if item.isFolder, let entry = folderEntry {
                        // Inside the panel (decision 54), at once; the first click changed the selection: give it back.
                        Motion.instantly {
                            navigation.enter(item.url, in: entry.id, root: entry.root)
                            selection.restoreBeforeFolderClick(item.url)
                        }
                    } else {
                        openRequests.request(ActionTargets.resolve(clicked: item.url, selected: selection.urls))
                    }
                }
            )
            .contextMenu { FileContextMenu(item: item) }
    }
}
