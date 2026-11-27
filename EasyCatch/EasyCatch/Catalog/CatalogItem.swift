//
//  CatalogItem.swift
//  EasyCatch
//
//  One entry in a folder's listing, with the metadata the panel (and later the AI grouping) needs.
//

import Foundation
import UniformTypeIdentifiers

nonisolated struct CatalogItem: Identifiable, Hashable, Sendable {
    let url: URL
    /// The name Finder shows (respects the user's "show all filename extensions" setting).
    let name: String
    /// The kind as Finder words it ("PNG image", "Folder"), already localised.
    let kind: String
    let contentType: UTType?
    /// A real folder. App bundles and documents that are folders on disk (packages) count as files, as in Finder.
    let isFolder: Bool
    /// Size in bytes. `nil` for folders.
    let size: Int?
    let dateAdded: Date
    let dateModified: Date

    var id: URL { url }

    init(
        url: URL, name: String? = nil, kind: String = "Document", contentType: UTType? = nil,
        isFolder: Bool = false, size: Int? = nil, dateAdded: Date = .distantPast,
        dateModified: Date = .distantPast
    ) {
        self.url = url
        self.name = name ?? url.lastPathComponent
        self.kind = kind
        self.contentType = contentType
        self.isFolder = isFolder
        self.size = size
        self.dateAdded = dateAdded
        self.dateModified = dateModified
    }
}
