//
//  FolderStoreTests.swift
//  EasyCatchTests
//
//  The folder list's rules: saving and reloading, order and labels, stale and missing folders.
//  A fake stands in for the file system so every case can be set up exactly.
//

import Foundation
import Testing

@testable import EasyCatch

@MainActor
final class FakeBookmarks: BookmarkAccess {
    /// Folders that exist on the fake disk.
    var existing: Set<String> = []
    /// Bookmarks (by original path) that resolve but report themselves as stale.
    var stale: Set<String> = []
    /// Bookmarks (by original path) that no longer resolve at all.
    var unresolvable: Set<String> = []
    /// Folders that were moved: original path → where the bookmark now points.
    var moved: [String: String] = [:]
    private(set) var started: [String] = []
    private(set) var stopped: [String] = []
    /// Every start and stop, in order: "start /path", "stop /path".
    private(set) var events: [String] = []
    private var made = 0

    /// Bookmark data is "<serial>|<path>", so a recreated bookmark is visibly different from the old one.
    func makeBookmark(for url: URL) throws -> Data {
        made += 1
        return Data("\(made)|\(url.standardizedFileURL.path)".utf8)
    }

    func resolve(_ bookmark: Data) throws -> (url: URL, isStale: Bool) {
        let path = String(String(decoding: bookmark, as: UTF8.self).split(separator: "|", maxSplits: 1)[1])
        if unresolvable.contains(path) { throw CocoaError(.fileNoSuchFile) }
        let target = moved[path] ?? path
        return (URL(fileURLWithPath: target, isDirectory: true), stale.contains(path) || moved[path] != nil)
    }

    func startAccess(_ url: URL) -> Bool {
        started.append(url.path)
        events.append("start \(url.path)")
        return true
    }

    func stopAccess(_ url: URL) {
        stopped.append(url.path)
        events.append("stop \(url.path)")
    }

    func folderExists(at url: URL) -> Bool { existing.contains(url.standardizedFileURL.path) }
}

@MainActor
struct FolderStoreTests {
    let file: URL
    let fake = FakeBookmarks()

    init() {
        file = FileManager.default.temporaryDirectory
            .appendingPathComponent("EasyCatchTests-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("folders.json")
    }

    private func folder(_ path: String) -> URL {
        fake.existing.insert(path)
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private func reopened() -> FolderStore { FolderStore(fileURL: file, access: fake) }

    @Test func addedFoldersSurviveARelaunchInOrder() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/Users/test/Downloads"))
        try store.add(folder("/Users/test/Desktop"))
        try store.add(folder("/Users/test/Projects"))

        let again = reopened()
        #expect(again.folders.map(\.name) == ["Downloads", "Desktop", "Projects"])
        #expect(again.folders.allSatisfy { $0.status == .available })
        #expect(again.folders.map(\.id) == store.folders.map(\.id))
    }

    @Test func reorderAndLabelsSurviveARelaunch() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Two"))
        try store.add(folder("/a/Three"))
        store.move(fromOffsets: [2], toOffset: 0)
        store.rename(store.folders[1].id, to: "  First  ")

        let again = reopened()
        #expect(again.folders.map(\.name) == ["Three", "First", "Two"])
    }

    @Test func blankLabelGoesBackToTheFolderName() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Invoices"))
        let id = store.folders[0].id
        store.rename(id, to: "Bills")
        #expect(store.folders[0].name == "Bills")
        store.rename(id, to: "   ")
        #expect(store.folders[0].name == "Invoices")
        #expect(reopened().folders[0].record.label == nil)
    }

    @Test func savingTheOwnNameUnchangedKeepsNoLabel() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Invoices"))
        let id = store.folders[0].id
        store.rename(id, to: "Bills")
        store.rename(id, to: " Invoices ")
        #expect(store.folders[0].record.label == nil)
        #expect(store.folders[0].name == "Invoices")
    }

    @Test func aRowWithoutALabelFollowsTheFolderWhenFinderRenamesIt() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Invoices"))
        store.rename(store.folders[0].id, to: "Invoices")  // Return without changing the name.
        fake.moved["/a/Invoices"] = "/a/Invoices 2026"
        fake.existing.insert("/a/Invoices 2026")
        #expect(reopened().folders[0].name == "Invoices 2026")
    }

    @Test func aLabelSurvivesARenameInFinder() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Projects"))
        store.rename(store.folders[0].id, to: "Work")
        fake.moved["/a/Projects"] = "/a/Projects 2026"
        fake.existing.insert("/a/Projects 2026")
        store.refresh()
        #expect(store.folders[0].name == "Work")
        #expect(store.folders[0].ownName == "Projects 2026")
        #expect(reopened().folders[0].name == "Work")
    }

    @Test func aLabelThatOnlyDiffersInCaseIsKept() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Invoices"))
        store.rename(store.folders[0].id, to: "invoices")
        #expect(store.folders[0].record.label == "invoices")
    }

    // MARK: Move Up and Move Down (Settings, decision 48)

    private func storeWithThree() throws -> FolderStore {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Two"))
        try store.add(folder("/a/Three"))
        return store
    }

    @Test func moveUpSwapsWithTheRowAbove() throws {
        let store = try storeWithThree()
        store.moveUp(store.folders[2].id)
        #expect(store.folders.map(\.name) == ["One", "Three", "Two"])
        #expect(reopened().folders.map(\.name) == ["One", "Three", "Two"])
    }

    @Test func moveDownSwapsWithTheRowBelow() throws {
        let store = try storeWithThree()
        store.moveDown(store.folders[0].id)
        #expect(store.folders.map(\.name) == ["Two", "One", "Three"])
        #expect(reopened().folders.map(\.name) == ["Two", "One", "Three"])
    }

    @Test func moveUpOnTheFirstRowAndMoveDownOnTheLastChangeNothing() throws {
        let store = try storeWithThree()
        store.moveUp(store.folders[0].id)
        store.moveDown(store.folders[2].id)
        #expect(store.folders.map(\.name) == ["One", "Two", "Three"])
    }

    @Test func movingAFolderThatIsNotInTheListChangesNothing() throws {
        let store = try storeWithThree()
        store.moveUp(UUID())
        store.moveDown(UUID())
        #expect(store.folders.map(\.name) == ["One", "Two", "Three"])
    }

    @Test func moveUpThenMoveDownGivesTheSameOrderBack() throws {
        let store = try storeWithThree()
        let id = store.folders[1].id
        store.moveUp(id)
        store.moveDown(id)
        #expect(store.folders.map(\.name) == ["One", "Two", "Three"])
    }

    @Test func addingTheSameFolderTwiceKeepsOne() throws {
        let store = FolderStore(fileURL: file, access: fake)
        let first = try store.add(folder("/a/Client"))
        let second = try store.add(URL(fileURLWithPath: "/a/./Client/", isDirectory: true))
        guard case .added(let id) = first else {
            Issue.record("first add should add")
            return
        }
        #expect(second == .alreadyAdded(id))
        #expect(store.folders.count == 1)
    }

    @Test func staleBookmarkIsRecreatedAndSaved() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Projects"))
        let original = store.folders[0].record.bookmark

        fake.stale.insert("/a/Projects")
        let again = reopened()
        #expect(again.folders[0].status == .available)
        #expect(again.folders[0].record.bookmark != original)

        fake.stale.removeAll()
        #expect(reopened().folders[0].record.bookmark == again.folders[0].record.bookmark)
    }

    @Test func movedFolderIsFollowedAndItsPathUpdated() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Projects"))
        fake.moved["/a/Projects"] = "/b/Projects 2026"
        fake.existing.insert("/b/Projects 2026")

        let again = reopened()
        #expect(again.folders[0].status == .available)
        #expect(again.folders[0].name == "Projects 2026")
        #expect(again.folders[0].record.lastKnownPath == "/b/Projects 2026")
    }

    @Test func folderThatCantBeResolvedShowsAsMissingAndStaysInTheList() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Projects"))
        try store.add(folder("/a/Client"))
        fake.unresolvable.insert("/a/Projects")

        let again = reopened()
        #expect(again.folders.map(\.status) == [.missing, .available])
        #expect(again.folders[0].name == "Projects")
        #expect(again.folders[0].url == nil)
    }

    @Test func deletedFolderShowsAsMissing() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Projects"))
        fake.existing.remove("/a/Projects")
        store.refresh()
        #expect(store.folders[0].status == .missing)
    }

    @Test func folderInTheTrashShowsAsMissing() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/Users/test/Projects"))
        fake.moved["/Users/test/Projects"] = "/Users/test/.Trash/Projects"
        fake.existing.insert("/Users/test/.Trash/Projects")

        #expect(reopened().folders[0].status == .missing)
    }

    @Test func missingFolderComesBackWhenItIsPutBack() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Projects"))
        fake.existing.remove("/a/Projects")
        store.refresh()
        #expect(store.folders[0].status == .missing)
        fake.existing.insert("/a/Projects")
        store.refresh()
        #expect(store.folders[0].status == .available)
    }

    @Test func locateKeepsThePlaceAndTheLabel() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Projects"))
        let id = store.folders[1].id
        store.rename(id, to: "Work")
        fake.unresolvable.insert("/a/Projects")
        store.refresh()
        #expect(store.folders[1].status == .missing)

        try store.relocate(id, to: folder("/b/Projects"))
        #expect(store.folders[1].id == id)
        #expect(store.folders[1].status == .available)
        #expect(store.folders[1].name == "Work")
        #expect(reopened().folders[1].record.lastKnownPath == "/b/Projects")
    }

    @Test func removeForgetsTheFolderAndStopsAccess() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Two"))
        store.remove(store.folders[0].id)
        #expect(store.folders.map(\.name) == ["Two"])
        #expect(fake.stopped.contains("/a/One"))
        #expect(reopened().folders.map(\.name) == ["Two"])
    }

    @Test func accessIsStartedAndStoppedInPairs() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        store.refresh()
        store.refresh()
        store.remove(store.folders[0].id)
        #expect(fake.started.count == fake.stopped.count)
    }

    @Test func unreadableFileStartsEmptyAndIsKeptAside() throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)

        let store = FolderStore(fileURL: file, access: fake)
        #expect(store.folders.isEmpty)
        let keptAside = file.deletingPathExtension().appendingPathExtension("unreadable.json")
        #expect(FileManager.default.fileExists(atPath: keptAside.path))
    }

    @Test func aFolderListThatExistsButCantBeReadIsKeptAside() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.path)

        let again = reopened()
        #expect(again.folders.isEmpty)
        let keptAside = file.deletingPathExtension().appendingPathExtension("unreadable.json")
        #expect(FileManager.default.fileExists(atPath: keptAside.path))

        // Adding a folder now writes a new list and leaves the kept one alone.
        try again.add(folder("/a/Two"))
        #expect(FileManager.default.fileExists(atPath: keptAside.path))
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: keptAside.path)
    }

    @Test func noFileMeansFirstRun() {
        #expect(FolderStore(fileURL: file, access: fake).folders.isEmpty)
    }

    // MARK: Adding a folder whose path a missing entry still holds

    @Test func addingAFolderAtAMissingEntrysPathBringsThatEntryBack() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Downloads"))
        let id = store.folders[1].id
        store.rename(id, to: "Incoming")
        fake.existing.remove("/a/Downloads")
        store.refresh()
        #expect(store.folders[1].status == .missing)

        // The user makes the folder again and picks it.
        let result = try store.add(folder("/a/Downloads"))

        #expect(result == .alreadyAdded(id))
        #expect(store.folders.count == 2)
        #expect(store.folders[1].id == id)
        #expect(store.folders[1].status == .available)
        #expect(store.folders[1].name == "Incoming")
        #expect(reopened().folders.map(\.name) == ["One", "Incoming"])
    }

    @Test func aMissingEntryIsMatchedEvenWithADotOrASlashInThePickedPath() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/Client"))
        fake.existing.remove("/a/Client")
        store.refresh()
        fake.existing.insert("/a/Client")

        try store.add(URL(fileURLWithPath: "/a/./Client/", isDirectory: true))

        #expect(store.folders.count == 1)
        #expect(store.folders[0].status == .available)
    }

    @Test func aMissingEntryDoesNotBlockADifferentFolder() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        fake.existing.remove("/a/One")
        store.refresh()

        let result = try store.add(folder("/a/Two"))

        guard case .added = result else {
            Issue.record("a different path should be added")
            return
        }
        #expect(store.folders.map(\.status) == [.missing, .available])
    }

    // MARK: Access during a refresh, and Locate… onto a folder that is already listed

    @Test func refreshStartsAccessAgainBeforeLettingGoOfTheOldOne() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        let before = fake.events.count

        store.refresh()
        #expect(Array(fake.events[before...]) == ["start /a/One", "stop /a/One"])
    }

    @Test func locateOntoAFolderThatIsAlreadyListedIsRefused() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Two"))
        let two = store.folders[1].id
        fake.existing.remove("/a/Two")
        store.refresh()

        #expect(throws: FolderStore.RelocateError.self) { try store.relocate(two, to: folder("/a/One")) }
        #expect(store.folders.count == 2)
        #expect(store.folders[1].status == .missing)
        #expect(store.folders[1].record.lastKnownPath == "/a/Two")
    }

    @Test func locateOntoAnotherMissingEntrysPathIsRefusedToo() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        try store.add(folder("/a/Two"))
        fake.existing.remove("/a/One")
        fake.existing.remove("/a/Two")
        store.refresh()

        let two = store.folders[1].id
        #expect(throws: FolderStore.RelocateError.self) { try store.relocate(two, to: folder("/a/One")) }
    }

    @Test func locateOntoANewPlaceStillWorks() throws {
        let store = FolderStore(fileURL: file, access: fake)
        try store.add(folder("/a/One"))
        let id = store.folders[0].id
        fake.existing.remove("/a/One")
        store.refresh()

        try store.relocate(id, to: folder("/b/One"))
        #expect(store.folders[0].status == .available)
        #expect(store.folders[0].record.lastKnownPath == "/b/One")
    }
}
