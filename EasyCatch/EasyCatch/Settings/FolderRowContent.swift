//
//  FolderRowContent.swift
//  EasyCatch
//
//  What one row of Settings → Folders shows, and which of its actions are on (decision 48, reference screens 11
//  and 12). Pure rules with no SwiftUI, so they can be unit-tested; the row view, its right-click menu and its
//  VoiceOver actions all read them, so they can't disagree.
//

import Foundation

struct FolderRowContent: Equatable {
    /// The label, or the folder's own name.
    let title: String
    /// The path with `~` for the home folder, or "Can't find <path>" when the folder is missing.
    let detail: String
    let symbol: String
    let isMissing: Bool
    /// Under the field while renaming.
    let renameHint: String
    /// Off on the first row.
    let canMoveUp: Bool
    /// Off on the last row.
    let canMoveDown: Bool
    /// Only a missing folder gets Locate… (in its row and in the right-click menu).
    let showsLocate: Bool

    /// - Parameters:
    ///   - index: the row's place in the list; `count`: how many rows there are.
    ///   - home: the folder shown as `~`. The app passes the real home, not the sandbox container's.
    init(folder: Folder, index: Int, count: Int, home: URL = RealHome.url) {
        // Asked once: it reads the disk, and the row is rebuilt on every render.
        let ownName = folder.ownName
        title = folder.record.label ?? ownName
        isMissing = folder.status == .missing
        let path = HomePath.abbreviated(folder.path, home: home)
        detail = isMissing ? String(localized: "Can't find \(path)") : path
        symbol = isMissing ? "exclamationmark.triangle" : folder.symbol
        renameHint = String(localized: "Empty it to go back to the folder's own name, \(ownName).")
        canMoveUp = index > 0
        canMoveDown = index < count - 1
        showsLocate = isMissing
    }
}

enum HomePath {
    /// `/Users/me/Documents` → `~/Documents`, as Finder writes it. Paths outside `home` are unchanged.
    /// Doesn't use `abbreviatingWithTildeInPath`: inside the sandbox that uses the app container as home.
    static func abbreviated(_ path: String, home: URL) -> String {
        let path = URL(fileURLWithPath: path).standardizedFileURL.path
        let home = home.standardizedFileURL.path
        if path == home { return "~" }
        let prefix = home.hasSuffix("/") ? home : home + "/"
        guard path.hasPrefix(prefix) else { return path }
        return "~/" + path.dropFirst(prefix.count)
    }
}
