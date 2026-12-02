//
//  SelectionModel.swift
//  EasyCatch
//
//  The selection as the views see it: one object shared by every folder, so the selection stays when the sidebar
//  switches folders (INTERACTION §3). The rules live in `Selection`.
//

import Foundation
import Observation

@Observable
final class SelectionModel {
    private(set) var selection = Selection()

    /// The file the keyboard just moved to. The views scroll it into sight.
    private(set) var reveal: URL?

    @ObservationIgnored private var typed = ""
    /// The selection as it was just before a plain click on a folder replaced it, with that folder and the time
    /// (decision 54). It is only good for a double-click on that same folder, soon after.
    @ObservationIgnored private var beforeFolderClick: (folder: URL, selection: Selection, at: Date)?

    /// How long a remembered selection stays good: long enough for the slowest double-click.
    static let folderClickWindow: TimeInterval = 2
    @ObservationIgnored private var lastKeyTime = Date.distantPast

    var isEmpty: Bool { selection.isEmpty }
    var count: Int { selection.count }
    var urls: [URL] { selection.items }

    func isSelected(_ url: URL) -> Bool { selection.contains(url) }

    // MARK: Mouse

    func click(_ url: URL) { selection.click(url) }
    func toggle(_ url: URL) { selection.toggle(url) }
    func extend(to url: URL, in visible: [URL]) { selection.extend(to: url, in: visible) }
    func selectAll(_ visible: [URL]) { selection.selectAll(visible) }
    func clear() { selection.clear() }
    func clear(visible: [URL]) { selection.clear(visible: visible) }

    // MARK: Going into a folder

    /// A plain click on a folder is about to replace the selection: remember it, so that a double-click which goes into
    /// the folder can give it back. Otherwise opening a folder would wipe out what you gathered (decision 54).
    func rememberBeforeFolderClick(_ folder: URL, now: Date = .now) {
        beforeFolderClick = (folder, selection, now)
    }

    /// Gives the selection back as it was before the click that began a double-click into `folder`. Does nothing
    /// unless that click was on this same folder a moment ago (a ⌘-double-click, or a click long ago, must not bring
    /// back an old selection), and works once. Files that have gone since are dropped by the panel's usual pruning.
    func restoreBeforeFolderClick(_ folder: URL, now: Date = .now) {
        defer { beforeFolderClick = nil }
        guard let saved = beforeFolderClick, FolderPath.path(saved.folder) == FolderPath.path(folder),
            now.timeIntervalSince(saved.at) <= Self.folderClickWindow
        else { return }
        selection = saved.selection
    }

    // MARK: Drag

    func beginDrag(_ dragged: [URL]) { selection.beginDrag(dragged) }

    // MARK: Keyboard

    /// Moves to the file an arrow key points at. With ⇧ the selection is extended, otherwise it follows the cursor.
    func move(_ direction: Direction, extend: Bool, rows: [[URL]], visible: [URL], isList: Bool = false) {
        guard let target = Navigation.target(from: selection.focus, direction, rows: rows, isList: isList) else {
            return
        }
        if extend { selection.extend(to: target, in: visible) } else { selection.click(target) }
        reveal = target
    }

    /// Typing letters: keeps the letters typed in the last second and selects the first file that starts with them.
    func type(_ characters: String, in items: [CatalogItem], now: Date = .now) {
        if now.timeIntervalSince(lastKeyTime) > 1 { typed = "" }
        lastKeyTime = now
        typed += characters
        guard let match = TypeAhead.match(typed, in: items) else { return }
        selection.click(match)
        reveal = match
    }

    // MARK: Keeping it true

    /// Drops files that are gone. Called when a folder's listing changes and when folders leave the list.
    func prune(where isGone: (URL) -> Bool) { selection.prune(where: isGone) }

    /// Drops files whose folder is gone: its last listing failed and it is no longer on disk (deleted, renamed or moved
    /// behind our back). A folder that exists but can't be read keeps its selected files (Akhil, 2026-11-26).
    func pruneFilesInMissingFolders(unreadable: (URL) -> Bool, exists: (URL) -> Bool) {
        selection.prune { file in
            let folder = file.deletingLastPathComponent()
            return unreadable(folder) && !exists(folder)
        }
    }

    /// Drops files whose folder left the list. See `Selection.keepOnly(inFolders:)`.
    func keepOnly(inFolders folders: [URL]) { selection.keepOnly(inFolders: folders) }
}
