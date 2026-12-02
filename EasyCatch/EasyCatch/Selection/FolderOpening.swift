//
//  FolderOpening.swift
//  EasyCatch
//
//  Return and ⌘↓ go into a folder (decision 54): only when exactly one item is selected and it is a real folder. A
//  package (an app, a Keynote file) is a file here, as in decision 38. ⌘O, which opens the selection in Finder, is
//  not affected.
//

import Foundation

nonisolated enum FolderOpening {
    /// The folder Return or ⌘↓ would go into, if any. `items` is what the panel shows.
    static func target(selected: [URL], items: [CatalogItem]) -> URL? {
        guard selected.count == 1, let url = selected.first,
            let item = items.first(where: { $0.url == url }), item.isFolder
        else { return nil }
        return url
    }
}
