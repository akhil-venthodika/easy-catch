//
//  Catalog.swift
//  EasyCatch
//
//  The Catalog layer (ARCHITECTURE §2): what is inside each watched folder, kept up to date.
//  Reading only. It lists any folder location, not only the ones in the sidebar, so opening a subfolder
//  later is a screen to build, not a new layer (PLAN O9).
//

import Foundation
import Observation
import os

private let log = Logger(subsystem: "com.akhilv.EasyCatch", category: "catalog")

@Observable
final class Catalog {
    typealias WatcherFactory =
        (_ folder: URL, _ onChange: @escaping @MainActor () -> Void, _ onLost: @escaping @MainActor () -> Void)
        -> (any FolderWatching)?

    /// The real watcher: a dispatch source on the folder (decision 29).
    static let liveWatcher: WatcherFactory = { folder, onChange, onLost in
        FolderWatcher(folder: folder, onChange: onChange, onLost: onLost)
    }

    /// Items per folder, keyed by the folder's path. A folder is missing from here until its first listing arrives.
    private(set) var itemsByFolder: [String: [CatalogItem]] = [:]

    /// Folders whose last listing failed (no permission, an I/O error). The panel says "Can't read" for them; the list
    /// they had before is kept (not shown), so a selection in them isn't lost. Cleared by the next listing that works.
    private(set) var unreadable: Set<String> = []

    /// Goes up every time any folder's listing changes. Lets the selection check that its files still exist.
    private(set) var revision = 0

    /// Called when a watched folder was renamed, moved, deleted or became unreadable. The owner of the folder list
    /// should check its folders again (`FolderStore.refresh()`) and then call `watch(_:)` with the result.
    @ObservationIgnored var onFolderLost: (() -> Void)?

    @ObservationIgnored private let lister: any FolderListing
    @ObservationIgnored private let makeWatcher: WatcherFactory
    @ObservationIgnored private var watchers: [String: any FolderWatching] = [:]
    @ObservationIgnored private var generations: [String: Int] = [:]
    /// The last listing number handed out, for every folder together. It never goes back, so a listing from before
    /// a folder was forgotten can't match the number of a newer one when the folder is watched again.
    @ObservationIgnored private var lastToken = 0
    /// The folders `watch(_:)` was last given, by key, whether or not a watcher could start for them.
    @ObservationIgnored private var wanted: [String: URL] = [:]

    init(lister: any FolderListing = FileSystemLister(), makeWatcher: @escaping WatcherFactory = Catalog.liveWatcher) {
        self.lister = lister
        self.makeWatcher = makeWatcher
    }

    // MARK: Reading

    func items(in folder: URL) -> [CatalogItem] {
        itemsByFolder[Self.key(folder)] ?? []
    }

    /// `false` until the first listing of the folder has arrived (or failed): tells "still loading" apart from "empty".
    func hasLoaded(_ folder: URL) -> Bool {
        let key = Self.key(folder)
        return itemsByFolder[key] != nil || unreadable.contains(key)
    }

    /// `true` when the last listing of the folder failed.
    func couldntRead(_ folder: URL) -> Bool {
        unreadable.contains(Self.key(folder))
    }

    /// Whether a file is still in its folder: `nil` when that folder hasn't been listed yet (so nothing is known).
    func contains(_ file: URL) -> Bool? {
        guard let items = itemsByFolder[Self.key(file.deletingLastPathComponent())] else { return nil }
        return items.contains { $0.url == file }
    }

    // MARK: Watching

    /// Keeps exactly these folders watched: starts watching new ones (and lists them), stops and forgets the rest.
    func watch(_ folders: [URL]) {
        var wanted: [String: URL] = [:]
        for folder in folders where wanted[Self.key(folder)] == nil { wanted[Self.key(folder)] = folder }
        self.wanted = wanted

        let known = Set(watchers.keys).union(itemsByFolder.keys).union(unreadable).union(generations.keys)
        for key in known where wanted[key] == nil { forget(key) }

        for (key, folder) in wanted where watchers[key] == nil {
            watchers[key] = makeWatcher(
                folder,
                { [weak self] in self?.scan(folder) },
                { [weak self] in self?.lost(key) })
            if watchers[key] == nil { log.error("Can't watch \(key, privacy: .private)") }
            scan(folder)
        }
    }

    /// Lists every wanted folder again. Call when the panel opens: it covers edits the watcher can't see, and
    /// folders no watcher could start for.
    func rescanAll() {
        for folder in wanted.values { scan(folder) }
    }

    // MARK: Scanning

    private func scan(_ folder: URL) {
        let key = Self.key(folder)
        lastToken += 1
        let token = lastToken
        generations[key] = token
        let lister = lister
        Task {
            let result = await Self.list(folder, with: lister)
            // A newer listing started, or the folder is no longer watched: this answer is out of date.
            guard generations[key] == token else { return }
            switch result {
            case .success(let items):
                unreadable.remove(key)
                itemsByFolder[key] = items
                revision += 1
            case .failure(let error):
                log.notice("Can't list \(key, privacy: .private): \(error.localizedDescription, privacy: .public)")
                // Keep the last good listing: a failed one is not an empty folder, and must not empty the selection.
                // The owner hears about it once, when the folder first fails: asking it to check its folders again
                // can start another listing, and telling it every time would loop for a folder that stays unreadable.
                if unreadable.insert(key).inserted { onFolderLost?() }
            }
        }
    }

    /// Off the main thread: a big folder (hundreds of files) must not stall the panel.
    @concurrent private static func list(_ folder: URL, with lister: any FolderListing) async -> Result<
        [CatalogItem], any Error
    > {
        Result { try lister.items(in: folder) }
    }

    private func lost(_ key: String) {
        watchers[key]?.stop()
        watchers[key] = nil
        onFolderLost?()
    }

    private func forget(_ key: String) {
        watchers[key]?.stop()
        watchers[key] = nil
        generations[key] = nil
        itemsByFolder[key] = nil
        unreadable.remove(key)
        revision += 1
    }

    private static func key(_ folder: URL) -> String {
        folder.standardizedFileURL.path
    }
}
