//
//  CatalogTests.swift
//  EasyCatchTests
//
//  The Catalog's own rules, with a fake disk and fake watchers so every case can be set up exactly.
//

import Foundation
import Testing

@testable import EasyCatch

/// A fake disk: what each folder contains, which ones can't be read, and how long each listing takes.
nonisolated final class FakeLister: FolderListing, @unchecked Sendable {
    private let lock = NSLock()
    private var contents: [String: [CatalogItem]] = [:]
    private var unreadable: Set<String> = []
    private var delays: [Double] = []
    private var counts: [String: Int] = [:]

    func set(_ names: [String], in folder: String) {
        lock.withLock { contents[folder] = names.map { makeItem($0, in: folder) } }
    }

    func makeUnreadable(_ folder: String) { lock.withLock { _ = unreadable.insert(folder) } }
    func makeReadable(_ folder: String) { lock.withLock { _ = unreadable.remove(folder) } }

    /// The next listings take these many seconds each, in order (one value is used per call).
    func delayNextListings(_ seconds: [Double]) { lock.withLock { delays = seconds } }

    func listings(of folder: String) -> Int { lock.withLock { counts[folder] ?? 0 } }

    func items(in folder: URL) throws -> [CatalogItem] {
        let path = folder.standardizedFileURL.path
        let (result, delay): ([CatalogItem]?, Double) = lock.withLock {
            counts[path, default: 0] += 1
            let delay = delays.isEmpty ? 0 : delays.removeFirst()
            return (unreadable.contains(path) ? nil : contents[path] ?? [], delay)
        }
        if delay > 0 { Thread.sleep(forTimeInterval: delay) }
        guard let result else { throw CocoaError(.fileReadNoSuchFile) }
        return result
    }
}

@MainActor
final class FakeWatcher: FolderWatching {
    let folder: String
    let onChange: @MainActor () -> Void
    let onLost: @MainActor () -> Void
    private(set) var isStopped = false

    init(folder: String, onChange: @escaping @MainActor () -> Void, onLost: @escaping @MainActor () -> Void) {
        self.folder = folder
        self.onChange = onChange
        self.onLost = onLost
    }

    func stop() { isStopped = true }
}

@MainActor
final class FakeWatchers {
    private(set) var created: [FakeWatcher] = []
    var canStart = true

    var factory: Catalog.WatcherFactory {
        { [self] folder, onChange, onLost in
            guard canStart else { return nil }
            let watcher = FakeWatcher(folder: folder.standardizedFileURL.path, onChange: onChange, onLost: onLost)
            created.append(watcher)
            return watcher
        }
    }

    func active(_ folder: String) -> FakeWatcher? { created.last { $0.folder == folder && !$0.isStopped } }
    func all(_ folder: String) -> [FakeWatcher] { created.filter { $0.folder == folder } }
}

@MainActor
struct CatalogTests {
    let disk = FakeLister()
    let watchers = FakeWatchers()
    let catalog: Catalog

    private let downloads = URL(fileURLWithPath: "/Users/test/Downloads", isDirectory: true)
    private let desktop = URL(fileURLWithPath: "/Users/test/Desktop", isDirectory: true)

    init() {
        catalog = Catalog(lister: disk, makeWatcher: watchers.factory)
        disk.set(["a.txt", "b.txt"], in: "/Users/test/Downloads")
        disk.set(["c.txt"], in: "/Users/test/Desktop")
    }

    private func names(_ folder: URL) -> [String] { catalog.items(in: folder).map(\.name).sorted() }

    @Test func watchingListsEachFolderAndStartsOneWatcherEach() async {
        catalog.watch([downloads, desktop])
        #expect(await waitUntil { catalog.hasLoaded(downloads) && catalog.hasLoaded(desktop) })
        #expect(names(downloads) == ["a.txt", "b.txt"])
        #expect(names(desktop) == ["c.txt"])
        #expect(watchers.created.count == 2)
    }

    @Test func aFolderIsNotLoadedUntilItsFirstListingArrives() async {
        disk.delayNextListings([0.3])
        catalog.watch([downloads])
        #expect(!catalog.hasLoaded(downloads))
        #expect(catalog.items(in: downloads).isEmpty)
        #expect(await waitUntil { catalog.hasLoaded(downloads) })
        #expect(names(downloads) == ["a.txt", "b.txt"])
    }

    @Test func anEmptyFolderIsLoadedButEmpty() async {
        disk.set([], in: "/Users/test/Desktop")
        catalog.watch([desktop])
        #expect(await waitUntil { catalog.hasLoaded(desktop) })
        #expect(catalog.items(in: desktop).isEmpty)
    }

    @Test func aChangeReportedByTheWatcherListsTheFolderAgain() async throws {
        catalog.watch([downloads])
        #expect(await waitUntil { catalog.hasLoaded(downloads) })

        disk.set(["a.txt", "b.txt", "new download.pdf"], in: "/Users/test/Downloads")
        try #require(watchers.active("/Users/test/Downloads")).onChange()
        #expect(await waitUntil { names(downloads).count == 3 })
        #expect(names(downloads).contains("new download.pdf"))
    }

    @Test func watchingTheSameFolderTwiceWritingItDifferentlyKeepsOneWatcher() async {
        catalog.watch([downloads, URL(fileURLWithPath: "/Users/test/Downloads/")])
        catalog.watch([downloads])
        #expect(watchers.created.count == 1)
    }

    @Test func callingWatchAgainDoesNotRestartWatchersOrListings() async {
        catalog.watch([downloads])
        #expect(await waitUntil { catalog.hasLoaded(downloads) })
        catalog.watch([downloads])
        try? await Task.sleep(for: .milliseconds(100))
        #expect(watchers.created.count == 1)
        #expect(disk.listings(of: "/Users/test/Downloads") == 1)
    }

    @Test func foldersLeftOutOfTheListAreStoppedAndForgotten() async throws {
        catalog.watch([downloads, desktop])
        #expect(await waitUntil { catalog.hasLoaded(downloads) && catalog.hasLoaded(desktop) })
        let desktopWatcher = try #require(watchers.active("/Users/test/Desktop"))

        catalog.watch([downloads])
        #expect(desktopWatcher.isStopped)
        #expect(!catalog.hasLoaded(desktop))
        #expect(catalog.items(in: desktop).isEmpty)
        #expect(catalog.hasLoaded(downloads))
    }

    @Test func aListingThatFinishesAfterTheFolderWasRemovedIsIgnored() async {
        disk.delayNextListings([0.3])
        catalog.watch([desktop])
        catalog.watch([])
        try? await Task.sleep(for: .milliseconds(600))
        #expect(!catalog.hasLoaded(desktop))
    }

    @Test func anOlderSlowListingNeverOverwritesANewerOne() async throws {
        // The first listing starts, reads the old state and is then slow. Meanwhile a change arrives and a second,
        // fast listing reads the new state. When the slow one finally finishes, its old answer must be thrown away.
        disk.delayNextListings([0.4, 0])
        catalog.watch([downloads])
        #expect(await waitUntil { disk.listings(of: "/Users/test/Downloads") == 1 })

        disk.set(["a.txt", "b.txt", "c.txt"], in: "/Users/test/Downloads")
        try #require(watchers.active("/Users/test/Downloads")).onChange()
        #expect(await waitUntil { names(downloads) == ["a.txt", "b.txt", "c.txt"] })

        try await Task.sleep(for: .milliseconds(700))
        #expect(names(downloads) == ["a.txt", "b.txt", "c.txt"])
        #expect(disk.listings(of: "/Users/test/Downloads") == 2)
    }

    @Test func aListingFromBeforeAFolderWasForgottenNeverOverwritesTheNewOne() async throws {
        // Found by the whole-branch review (2026-11-27). The first listing starts and is slow. The folder is removed
        // and added again while it runs, and the new listing reads the new state quickly. The old answer, which
        // finishes last, must still be thrown away: the folder's listing numbers must not start again from 1.
        disk.delayNextListings([0.4, 0])
        catalog.watch([downloads])
        #expect(await waitUntil { disk.listings(of: "/Users/test/Downloads") == 1 })

        catalog.watch([])  // removed
        disk.set(["a.txt", "b.txt", "c.txt"], in: "/Users/test/Downloads")
        catalog.watch([downloads])  // added again
        #expect(await waitUntil { names(downloads) == ["a.txt", "b.txt", "c.txt"] })

        try await Task.sleep(for: .milliseconds(700))
        #expect(names(downloads) == ["a.txt", "b.txt", "c.txt"])
    }

    @Test func aLostFolderStopsItsWatcherAndTellsTheOwner() async throws {
        var told = 0
        catalog.onFolderLost = { told += 1 }
        catalog.watch([downloads])
        #expect(await waitUntil { catalog.hasLoaded(downloads) })

        let watcher = try #require(watchers.active("/Users/test/Downloads"))
        watcher.onLost()
        #expect(watcher.isStopped)
        #expect(told == 1)

        // The owner checks its folders again and watches them: a fresh watcher starts for the new place.
        catalog.watch([downloads])
        #expect(watchers.all("/Users/test/Downloads").count == 2)
        #expect(watchers.active("/Users/test/Downloads") != nil)
    }

    // MARK: A folder that can't be listed

    @Test func aFolderThatCantBeReadIsMarkedAndTellsTheOwner() async {
        var told = 0
        catalog.onFolderLost = { told += 1 }
        disk.makeUnreadable("/Users/test/Desktop")
        catalog.watch([desktop])
        #expect(await waitUntil { told >= 1 })
        #expect(catalog.hasLoaded(desktop))
        #expect(catalog.couldntRead(desktop))
        #expect(catalog.items(in: desktop).isEmpty)
    }

    @Test func anOwnerThatWatchesAgainDoesNotStartALoop() async throws {
        // No watcher could start and the folder can't be listed: the owner's "check my folders again" starts another
        // listing, which must not tell it again, or the two would go round forever.
        watchers.canStart = false
        disk.makeUnreadable("/Users/test/Desktop")
        var told = 0
        let catalog = catalog
        let desktop = desktop
        catalog.onFolderLost = {
            told += 1
            catalog.watch([desktop])
        }
        catalog.watch([desktop])
        #expect(await waitUntil { told >= 1 })
        try await Task.sleep(for: .milliseconds(300))
        #expect(told == 1)
        #expect(disk.listings(of: "/Users/test/Desktop") == 2)  // the first, and the one the owner's watch started
    }

    @Test func aFailedListingKeepsTheLastGoodOne() async throws {
        catalog.watch([downloads])
        #expect(await waitUntil { catalog.hasLoaded(downloads) })
        let file = try #require(catalog.items(in: downloads).first).url

        disk.makeUnreadable("/Users/test/Downloads")
        catalog.rescanAll()
        #expect(await waitUntil { catalog.couldntRead(downloads) })
        #expect(names(downloads) == ["a.txt", "b.txt"])
        // Its files are still known, so a selection in this folder is not pruned away.
        #expect(catalog.contains(file) == true)
    }

    @Test func aListingThatWorksAgainClearsTheMark() async {
        disk.makeUnreadable("/Users/test/Desktop")
        catalog.watch([desktop])
        #expect(await waitUntil { catalog.couldntRead(desktop) })

        disk.makeReadable("/Users/test/Desktop")
        catalog.rescanAll()
        #expect(await waitUntil { !catalog.couldntRead(desktop) && names(desktop) == ["c.txt"] })
    }

    @Test func aFailedFolderThatLeavesTheListIsForgotten() async {
        disk.makeUnreadable("/Users/test/Desktop")
        catalog.watch([desktop])
        #expect(await waitUntil { catalog.couldntRead(desktop) })

        catalog.watch([])
        #expect(!catalog.couldntRead(desktop))
        #expect(!catalog.hasLoaded(desktop))
    }

    @Test func rescanAllListsEveryWatchedFolderAgain() async {
        catalog.watch([downloads, desktop])
        #expect(await waitUntil { catalog.hasLoaded(downloads) && catalog.hasLoaded(desktop) })

        disk.set(["a.txt"], in: "/Users/test/Downloads")
        disk.set(["c.txt", "d.txt"], in: "/Users/test/Desktop")
        catalog.rescanAll()
        #expect(await waitUntil { names(downloads) == ["a.txt"] && names(desktop) == ["c.txt", "d.txt"] })
    }

    @Test func rescanAllAlsoCoversAFolderWhoseWatcherNeverStarted() async {
        watchers.canStart = false
        catalog.watch([downloads])
        #expect(await waitUntil { catalog.hasLoaded(downloads) })

        disk.set(["a.txt"], in: "/Users/test/Downloads")
        catalog.rescanAll()
        #expect(await waitUntil { names(downloads) == ["a.txt"] })
    }

    @Test func aFolderThatCantBeWatchedIsStillListed() async {
        watchers.canStart = false
        catalog.watch([downloads])
        #expect(await waitUntil { catalog.hasLoaded(downloads) })
        #expect(names(downloads) == ["a.txt", "b.txt"])
        #expect(watchers.created.isEmpty)
    }
}
