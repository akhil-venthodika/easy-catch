//
//  FolderLister.swift
//  EasyCatch
//
//  Reading a folder's contents. A protocol, so the Catalog can be tested without a real disk.
//  Reading only: nothing here changes a file (ARCHITECTURE §2).
//

import Foundation
import UniformTypeIdentifiers

nonisolated protocol FolderListing: Sendable {
    /// The visible entries directly inside `folder`. Throws if the folder can't be read.
    func items(in folder: URL) throws -> [CatalogItem]
}

nonisolated struct FileSystemLister: FolderListing {
    private static let keys: [URLResourceKey] = [
        .localizedNameKey, .localizedTypeDescriptionKey, .contentTypeKey, .isDirectoryKey, .isPackageKey,
        .fileSizeKey, .addedToDirectoryDateKey, .contentModificationDateKey, .creationDateKey,
    ]

    func items(in folder: URL) throws -> [CatalogItem] {
        // `.skipsHiddenFiles` covers dot files and files flagged hidden; the filter adds partial downloads.
        let urls = try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: Self.keys, options: [.skipsHiddenFiles])
        return urls.compactMap(item(at:))
    }

    private func item(at url: URL) -> CatalogItem? {
        guard FileFilter.isVisible(name: url.lastPathComponent) else { return nil }
        // A file can vanish between listing and reading its details (a download finishing); skip it.
        guard let values = try? url.resourceValues(forKeys: Set(Self.keys)) else { return nil }
        let modified = values.contentModificationDate ?? values.creationDate ?? .distantPast
        let isFolder = (values.isDirectory ?? false) && !(values.isPackage ?? false)
        return CatalogItem(
            url: url,
            name: values.localizedName ?? url.lastPathComponent,
            kind: values.localizedTypeDescription ?? (isFolder ? "Folder" : "Document"),
            contentType: values.contentType,
            isFolder: isFolder,
            size: isFolder ? nil : values.fileSize,
            dateAdded: values.addedToDirectoryDate ?? values.creationDate ?? modified,
            dateModified: modified)
    }
}
