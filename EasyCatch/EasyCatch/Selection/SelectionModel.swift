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

    /// Drops files whose folder left the list. See `Selection.keepOnly(inFolders:)`.
    func keepOnly(inFolders folders: [URL]) { selection.keepOnly(inFolders: folders) }
}
