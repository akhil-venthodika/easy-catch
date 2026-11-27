//
//  FolderStore.swift
//  EasyCatch
//
//  The Folders layer (ARCHITECTURE §2): the user's folder list, its order and labels, and access to each folder.
//  Saved as a small JSON file in Application Support. Reading only: nothing here changes the user's files.
//

import Foundation
import Observation
import os

private let log = Logger(subsystem: "com.akhilv.EasyCatch", category: "folders")

@Observable
final class FolderStore {
    enum AddResult: Equatable {
        case added(Folder.ID)
        /// The folder is already in the list; nothing changed.
        case alreadyAdded(Folder.ID)
    }

    private(set) var folders: [Folder] = []

    @ObservationIgnored private let fileURL: URL
    @ObservationIgnored private let access: any BookmarkAccess

    init(fileURL: URL = FolderStore.defaultFileURL, access: any BookmarkAccess = SecurityScopedBookmarks()) {
        self.fileURL = fileURL
        self.access = access
        load()
    }

    /// `Application Support/com.akhilv.EasyCatch/folders.json`, inside the app's sandbox container.
    static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("com.akhilv.EasyCatch", isDirectory: true)
            .appendingPathComponent("folders.json")
    }

    func folder(_ id: Folder.ID?) -> Folder? {
        folders.first { $0.id == id }
    }

    // MARK: Changing the list

    /// Adds a folder picked by the user (or Downloads, which the app may open without a picker).
    @discardableResult
    func add(_ url: URL) throws -> AddResult {
        let path = url.standardizedFileURL.path
        if let existing = entry(at: path) {
            // The folder was missing and is back (or was just put back by the picker): bring the entry back, in the
            // same place in the list and with its label, instead of a second row for the same path.
            if existing.status == .missing { try relocate(existing.id, to: url) }
            return .alreadyAdded(existing.id)
        }
        let bookmark = try access.makeBookmark(for: url)
        let record = FolderRecord(id: UUID(), bookmark: bookmark, label: nil, lastKnownPath: path)
        folders.append(resolved(record).folder)
        save()
        return .added(record.id)
    }

    /// The entry for this path: where each folder is, or was last seen when it is missing (a missing entry has no
    /// `url`, and would otherwise let the same path in twice). `excluding` leaves one entry out of the search.
    private func entry(at path: String, excluding id: Folder.ID? = nil) -> Folder? {
        folders.first {
            $0.id != id
                && URL(fileURLWithPath: $0.url?.path ?? $0.record.lastKnownPath).standardizedFileURL.path == path
        }
    }

    func remove(_ id: Folder.ID) {
        guard let index = folders.firstIndex(where: { $0.id == id }) else { return }
        stopAccess(folders[index])
        folders.remove(at: index)
        save()
    }

    /// Same meaning as SwiftUI's `onMove`: `destination` is an index in the list before the move.
    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.map { folders[$0] }
        var rest = folders.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        let insertAt = destination - source.filter { $0 < destination }.count
        rest.insert(contentsOf: moving, at: min(max(insertAt, 0), rest.count))
        folders = rest
        save()
    }

    /// Move Up in Settings (right-click menu and VoiceOver, decision 48). Does nothing on the first row.
    func moveUp(_ id: Folder.ID) {
        guard let index = folders.firstIndex(where: { $0.id == id }), index > 0 else { return }
        move(fromOffsets: [index], toOffset: index - 1)
    }

    /// Move Down in Settings. Does nothing on the last row.
    func moveDown(_ id: Folder.ID) {
        guard let index = folders.firstIndex(where: { $0.id == id }), index < folders.count - 1 else { return }
        move(fromOffsets: [index], toOffset: index + 2)
    }

    /// Sets the user's label. A blank label, or the folder's own name unchanged, goes back to the folder's own name,
    /// so the row keeps following the folder if it is renamed in Finder (decision 48).
    func rename(_ id: Folder.ID, to label: String) {
        guard let index = folders.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let isOwnName = trimmed.isEmpty || trimmed == folders[index].ownName
        folders[index].record.label = isOwnName ? nil : trimmed
        save()
    }

    enum RelocateError: LocalizedError {
        /// Another entry already holds the new location: two rows for one folder would be wrong.
        case alreadyInList

        var errorDescription: String? { String(localized: "It's already in the list.") }
    }

    /// "Locate…" for a missing folder: points the same entry (same place in the list, same label) at a new location.
    /// Refused when another entry already holds that location.
    func relocate(_ id: Folder.ID, to url: URL) throws {
        guard let index = folders.firstIndex(where: { $0.id == id }) else { return }
        let path = url.standardizedFileURL.path
        if entry(at: path, excluding: id) != nil { throw RelocateError.alreadyInList }
        var record = folders[index].record
        record.bookmark = try access.makeBookmark(for: url)
        record.lastKnownPath = path
        // Start access to the new place before letting go of the old one, so it never drops to none in between.
        let old = folders[index]
        folders[index] = resolved(record).folder
        stopAccess(old)
        save()
    }

    /// Checks every folder again, for example when the panel opens: folders can be moved, deleted or put back at any time.
    func refresh() {
        var changed = false
        for index in folders.indices {
            // Start access again before letting go of the old one: a listing, a thumbnail or a drag that is under way
            // must never find the folder closed in between.
            let old = folders[index]
            let result = resolved(old.record)
            folders[index] = result.folder
            stopAccess(old)
            changed = changed || result.recordChanged
        }
        if changed { save() }
    }

    // MARK: Resolving

    private func resolved(_ record: FolderRecord) -> (folder: Folder, recordChanged: Bool) {
        var record = record
        guard let (url, isStale) = try? access.resolve(record.bookmark) else {
            log.notice("Can't resolve the bookmark for \(record.lastKnownPath, privacy: .private)")
            return (Folder(record: record, url: nil, status: .missing), false)
        }
        let isAccessing = access.startAccess(url)
        guard access.folderExists(at: url), !Self.isInTrash(url) else {
            if isAccessing { access.stopAccess(url) }
            return (Folder(record: record, url: nil, status: .missing), false)
        }
        var changed = false
        if isStale, let fresh = try? access.makeBookmark(for: url) {
            record.bookmark = fresh
            changed = true
        }
        let path = url.standardizedFileURL.path
        if record.lastKnownPath != path {
            record.lastKnownPath = path
            changed = true
        }
        return (Folder(record: record, url: url, status: .available, isAccessing: isAccessing), changed)
    }

    /// A bookmark follows a folder into the Trash. For the user that folder is gone.
    static func isInTrash(_ url: URL) -> Bool {
        let components = url.standardizedFileURL.pathComponents
        return components.contains(".Trash") || components.contains(".Trashes")
    }

    private func stopAccess(_ folder: Folder) {
        if folder.isAccessing, let url = folder.url { access.stopAccess(url) }
    }

    // MARK: Saving

    private struct SavedFile: Codable {
        var version: Int
        var folders: [FolderRecord]
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }  // No file yet: first run.
        do {
            let data = try Data(contentsOf: fileURL)
            let file = try JSONDecoder().decode(SavedFile.self, from: data)
            var changed = false
            folders = file.folders.map { record in
                let result = resolved(record)
                changed = changed || result.recordChanged
                return result.folder
            }
            if changed { save() }
        } catch {
            // Keep the unreadable file next to it rather than overwriting the user's list on the next save.
            let copy = fileURL.deletingPathExtension().appendingPathExtension("unreadable.json")
            try? FileManager.default.removeItem(at: copy)
            try? FileManager.default.moveItem(at: fileURL, to: copy)
            log.error(
                "Folder list unreadable, kept as \(copy.lastPathComponent, privacy: .public): \(error, privacy: .public)"
            )
        }
    }

    private func save() {
        let file = SavedFile(version: 1, folders: folders.map(\.record))
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(file)
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            log.error("Couldn't save the folder list: \(error, privacy: .public)")
        }
    }
}
