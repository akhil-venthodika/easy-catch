//
//  FileContextMenu.swift
//  EasyCatch
//
//  Right-click on a file (INTERACTION §6): Open · Quick Look · Show in Finder · Copy · Share…
//  It acts on the whole selection if the file is part of it, otherwise on that file alone (Finder's rule).
//

import SwiftUI

struct FileContextMenu: View {
    let item: CatalogItem

    @Environment(SelectionModel.self) private var selection
    @Environment(PreviewModel.self) private var preview
    @Environment(OpenRequests.self) private var openRequests

    var body: some View {
        let targets = ActionTargets.resolve(clicked: item.url, selected: selection.urls)
        Button("Open") { openRequests.request(targets) }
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

    func body(content: Content) -> some View {
        content
            // Simultaneous, so the single click still selects at once instead of waiting to see whether a second comes.
            .simultaneousGesture(
                TapGesture(count: 2).onEnded {
                    openRequests.request(ActionTargets.resolve(clicked: item.url, selected: selection.urls))
                }
            )
            .contextMenu { FileContextMenu(item: item) }
    }
}
