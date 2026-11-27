//
//  BookmarkAccess.swift
//  EasyCatch
//
//  Everything the folder list needs from the file system, behind one protocol so the rules can be unit-tested.
//  The real implementation follows spike 6 (decision 28).
//

import Foundation

protocol BookmarkAccess {
    func makeBookmark(for url: URL) throws -> Data
    func resolve(_ bookmark: Data) throws -> (url: URL, isStale: Bool)
    /// Starts security-scoped access. Returns whether it was started (and so must be stopped).
    func startAccess(_ url: URL) -> Bool
    func stopAccess(_ url: URL)
    func folderExists(at url: URL) -> Bool
}

/// Security-scoped bookmarks, as tested in spike 6: created with `.withSecurityScope`, resolved on launch,
/// recreated when stale, access started after resolving. No `bookmarks.app-scope` entitlement needed.
struct SecurityScopedBookmarks: BookmarkAccess {
    func makeBookmark(for url: URL) throws -> Data {
        try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    func resolve(_ bookmark: Data) throws -> (url: URL, isStale: Bool) {
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: bookmark, options: .withSecurityScope, relativeTo: nil,
            bookmarkDataIsStale: &isStale)
        return (url, isStale)
    }

    func startAccess(_ url: URL) -> Bool { url.startAccessingSecurityScopedResource() }

    func stopAccess(_ url: URL) { url.stopAccessingSecurityScopedResource() }

    func folderExists(at url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }
}
