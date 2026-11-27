//
//  Selection.swift
//  EasyCatch
//
//  The Selection layer (ARCHITECTURE §2): which files are selected, across folders, in the order they were picked.
//  Pure logic with no UI, so Finder's rules can be unit-tested (INTERACTION §3 and §4).
//

import Foundation

nonisolated struct Selection: Equatable, Sendable {
    /// Selected files in the order they were picked, from every folder.
    private(set) var items: [URL] = []
    /// Where a ⇧-click or ⇧-arrow range starts: the last file clicked.
    private(set) var anchor: URL?
    /// The file the keyboard moves from: the end of the latest click or range.
    private(set) var focus: URL?

    private var members: Set<URL> = []
    /// What was selected before the current ⇧-range began, so a second ⇧-click can shrink the range again.
    private var base: [URL] = []

    var isEmpty: Bool { items.isEmpty }
    var count: Int { items.count }

    func contains(_ url: URL) -> Bool { members.contains(url) }

    /// How many different folders the selected files are in: "3 selected in 2 folders".
    var folderCount: Int {
        Set(items.map { $0.deletingLastPathComponent().standardizedFileURL.path }).count
    }

    // MARK: Click

    /// A plain click: only this file, in every folder.
    mutating func click(_ url: URL) {
        set([url])
        anchor = url
        focus = url
        base = items
    }

    /// ⌘-click and the hover circle: adds the file, or removes it if it is already selected.
    mutating func toggle(_ url: URL) {
        if members.contains(url) {
            set(items.filter { $0 != url })
        } else {
            set(items + [url])
        }
        anchor = url
        focus = url
        base = items
    }

    /// ⇧-click and ⇧-arrows: the range from the anchor to `url`, in the order the folder shows its files.
    /// Ranges stay inside one folder: with no anchor in this folder it works as a plain click.
    mutating func extend(to url: URL, in visible: [URL]) {
        guard let anchor, let from = visible.firstIndex(of: anchor), let to = visible.firstIndex(of: url) else {
            click(url)
            return
        }
        let range = visible[min(from, to)...max(from, to)]
        let already = Set(base)
        set(base + range.filter { !already.contains($0) })
        focus = url
    }

    // MARK: Drag

    /// A drag picked up these files (INTERACTION §5). Dragging selected files leaves the selection as it is, so the same
    /// files can go to a second place. Dragging a file that isn't selected makes it the selection, as Finder does.
    mutating func beginDrag(_ dragged: [URL]) {
        guard let first = dragged.first, !dragged.allSatisfy(members.contains) else { return }
        set(dragged)
        anchor = first
        focus = first
        base = items
    }

    // MARK: Clear and select all

    /// ⌘A: adds every file this folder shows to whatever is selected elsewhere.
    mutating func selectAll(_ visible: [URL]) {
        set(items + visible.filter { !members.contains($0) })
        base = items
    }

    /// Esc and Clear: nothing selected, anywhere.
    mutating func clear() {
        set([])
        anchor = nil
        focus = nil
        base = []
    }

    /// A click on empty space: clears only the files this folder shows. Selections in other folders stay.
    mutating func clear(visible: [URL]) {
        let shown = Set(visible)
        set(items.filter { !shown.contains($0) })
        if let anchor, shown.contains(anchor) { self.anchor = nil }
        if let focus, shown.contains(focus) { self.focus = nil }
        base = items
    }

    /// Drops files that no longer exist or no longer belong to a folder in the list.
    mutating func prune(where isGone: (URL) -> Bool) {
        guard items.contains(where: isGone) else { return }
        set(items.filter { !isGone($0) })
        if let anchor, isGone(anchor) { self.anchor = nil }
        if let focus, isGone(focus) { self.focus = nil }
        base = base.filter { !isGone($0) }
    }

    /// Drops files whose folder is no longer in the list (or can't be found): only files directly inside `folders`
    /// stay selected. Called by the panel and by Remove in Settings, so it works while the panel is closed (decision 48).
    mutating func keepOnly(inFolders folders: [URL]) {
        let kept = Set(folders.map { $0.standardizedFileURL.path })
        prune { !kept.contains($0.deletingLastPathComponent().standardizedFileURL.path) }
    }

    private mutating func set(_ list: [URL]) {
        items = list
        members = Set(list)
    }
}

// MARK: - Keyboard

nonisolated enum Direction: Sendable {
    case left, right, up, down
}

nonisolated enum Navigation {
    /// The file an arrow key moves to. `rows` is the folder as it is laid out: for the grid each row of tiles (rows
    /// restart in every date group), for the list one file per row.
    /// - Left and right step through the files in order, wrapping from one row to the next.
    /// - Up and down keep the column, or the last tile when the row above or below is shorter.
    /// - At the ends nothing moves (`nil`), and in the list (`isList`) left and right do nothing. The caller says
    ///   whether it is the list: a grid whose date groups hold one file each has rows of one tile too.
    /// - With nothing focused, down and right start at the first file and up and left at the last.
    static func target(from focus: URL?, _ direction: Direction, rows: [[URL]], isList: Bool = false) -> URL? {
        let rows = rows.filter { !$0.isEmpty }
        let all = rows.flatMap { $0 }
        guard !all.isEmpty else { return nil }

        guard let focus, let row = rows.firstIndex(where: { $0.contains(focus) }),
            let column = rows[row].firstIndex(of: focus)
        else {
            return direction == .left || direction == .up ? all.last : all.first
        }

        switch direction {
        case .left, .right:
            if isList { return nil }
            guard let index = all.firstIndex(of: focus) else { return nil }
            let next = direction == .left ? index - 1 : index + 1
            return all.indices.contains(next) ? all[next] : nil
        case .up, .down:
            let next = row + (direction == .up ? -1 : 1)
            guard rows.indices.contains(next) else { return nil }
            return rows[next][min(column, rows[next].count - 1)]
        }
    }

    /// Splits a run of files into rows of `columns` tiles.
    static func rows(of urls: [URL], columns: Int) -> [[URL]] {
        let width = max(columns, 1)
        return stride(from: 0, to: urls.count, by: width).map { Array(urls[$0..<min($0 + width, urls.count)]) }
    }
}

nonisolated enum TypeAhead {
    /// Typing letters jumps to the first file whose name starts with them (Finder). Case and accents are ignored.
    static func match(_ text: String, in items: [CatalogItem]) -> URL? {
        guard !text.isEmpty else { return nil }
        return items.first {
            $0.name.range(of: text, options: [.anchored, .caseInsensitive, .diacriticInsensitive]) != nil
        }?.url
    }
}

// MARK: - Words

nonisolated enum SelectionSummary {
    /// "1 selected", "3 selected", "3 selected in 2 folders" (VOICE.md).
    static func title(count: Int, folders: Int) -> String {
        folders > 1
            ? String(localized: "\(count) selected in \(folders) folders") : String(localized: "\(count) selected")
    }
}
