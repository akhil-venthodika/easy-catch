//
//  FolderOwnNameTests.swift
//  EasyCatchTests
//
//  A folder's own name is looked up on the disk, and views read it while drawing (found by the whole-branch review,
//  2026-11-26): it is asked once, when the folder is built or its place changes, not on every read.
//

import Foundation
import Testing

@testable import EasyCatch

@MainActor
struct FolderOwnNameTests {
    private func record(_ path: String, label: String? = nil) -> FolderRecord {
        FolderRecord(id: UUID(), bookmark: Data(), label: label, lastKnownPath: path)
    }

    /// Counts the lookups. A class, so the closure that records them can be handed in.
    private final class Lookups {
        var count = 0
    }

    @Test func readingTheNameManyTimesAsksTheDiskOnce() {
        let lookups = Lookups()
        let folder = Folder(
            record: record("/a/Real Name"), url: nil, status: .missing,
            displayName: { _ in
                lookups.count += 1
                return "Looked Up Once"
            })

        for _ in 0..<10 { _ = folder.ownName }
        for _ in 0..<10 { _ = folder.name }

        // The answer differs from what the disk would say for this path, so a read that goes to the disk shows.
        #expect(lookups.count == 1)
        #expect(folder.ownName == "Looked Up Once")
        #expect(folder.name == "Looked Up Once")
    }

    @Test func aLabelIsShownWithoutAskingTheDiskAgain() {
        let lookups = Lookups()
        let folder = Folder(
            record: record("/a/Real Name", label: "Work"), url: nil, status: .missing,
            displayName: { _ in
                lookups.count += 1
                return "Looked Up Once"
            })

        #expect(folder.name == "Work")
        #expect(folder.ownName == "Looked Up Once")
        #expect(lookups.count == 1)
    }

    @Test func movingTheFolderToAnotherPlaceAsksAgain() throws {
        let temp = try TempFolder()
        let one = try temp.folder("One")
        let two = try temp.folder("Two")
        var folder = Folder(record: record(one.path), url: one, status: .available)
        #expect(folder.ownName == "One")

        folder.url = two
        #expect(folder.ownName == "Two")
        #expect(folder.name == "Two")
    }

    @Test func aMissingFolderTakesTheNameFromWhereItWasLastSeen() {
        var folder = Folder(record: record("/gone/Projects"), url: nil, status: .missing)
        #expect(folder.ownName == "Projects")

        folder.record.lastKnownPath = "/gone/Projects 2026"
        #expect(folder.ownName == "Projects 2026")
    }

    @Test func changingTheLabelKeepsTheOwnName() {
        var folder = Folder(record: record("/gone/Projects"), url: nil, status: .missing)
        folder.record.label = "Work"

        #expect(folder.ownName == "Projects")
        #expect(folder.name == "Work")
    }
}
