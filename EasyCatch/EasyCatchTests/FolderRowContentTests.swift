//
//  FolderRowContentTests.swift
//  EasyCatchTests
//
//  What a row in Settings → Folders shows and which actions it offers (decision 48, Figma 75:3528 and 78:3761).
//  Folders are built directly, with a made-up home, so nothing touches the file system or UserDefaults.
//

import Foundation
import Testing

@testable import EasyCatch

@MainActor
struct FolderRowContentTests {
    private let home = URL(fileURLWithPath: "/Users/test", isDirectory: true)

    private func folder(_ path: String, label: String? = nil, missing: Bool = false) -> Folder {
        let record = FolderRecord(id: UUID(), bookmark: Data(), label: label, lastKnownPath: path)
        return missing
            ? Folder(record: record, url: nil, status: .missing)
            : Folder(record: record, url: URL(fileURLWithPath: path, isDirectory: true), status: .available)
    }

    private func row(_ folder: Folder, index: Int = 0, count: Int = 1) -> FolderRowContent {
        FolderRowContent(folder: folder, index: index, count: count, home: home)
    }

    // MARK: The path with ~

    @Test func aFolderInsideHomeIsWrittenWithATilde() {
        #expect(HomePath.abbreviated("/Users/test/Documents/Work/Projects", home: home) == "~/Documents/Work/Projects")
    }

    @Test func theHomeFolderItselfIsATilde() {
        #expect(HomePath.abbreviated("/Users/test", home: home) == "~")
        #expect(HomePath.abbreviated("/Users/test/", home: home) == "~")
    }

    @Test func aFolderBesideHomeWithASimilarNameIsNotAbbreviated() {
        #expect(HomePath.abbreviated("/Users/testing/Projects", home: home) == "/Users/testing/Projects")
    }

    @Test func aFolderOutsideHomeKeepsItsFullPath() {
        #expect(HomePath.abbreviated("/Volumes/Archive/Clients", home: home) == "/Volumes/Archive/Clients")
    }

    @Test func dotsAndTrailingSlashesAreTidied() {
        #expect(HomePath.abbreviated("/Users/test/./Downloads/", home: home) == "~/Downloads")
    }

    // MARK: What the row shows

    @Test func anAvailableFolderShowsItsNameAndPath() {
        let content = row(folder("/Users/test/Documents/Work/Projects"))
        #expect(content.title == "Projects")
        #expect(content.detail == "~/Documents/Work/Projects")
        #expect(content.symbol == "folder")
        #expect(!content.isMissing)
        #expect(!content.showsLocate)
    }

    @Test func aLabelReplacesTheNameButNotThePath() {
        let content = row(folder("/Users/test/Documents/Work/Client", label: "Client files"))
        #expect(content.title == "Client files")
        #expect(content.detail == "~/Documents/Work/Client")
    }

    @Test func aMissingFolderSaysWhereItWasAndOffersLocate() {
        let content = row(folder("/Users/test/Documents/Invoices", missing: true))
        #expect(content.title == "Invoices")
        #expect(content.detail == "Can't find ~/Documents/Invoices")
        #expect(content.symbol == "exclamationmark.triangle")
        #expect(content.isMissing)
        #expect(content.showsLocate)
    }

    @Test func theRenameHintNamesTheFolderItsOwnName() {
        let content = row(folder("/Users/test/Documents/Work/Client", label: "Client files"))
        #expect(content.renameHint == "Empty it to go back to the folder's own name, Client.")
    }

    // MARK: Move Up and Move Down

    @Test func theFirstRowCanOnlyMoveDown() {
        let content = row(folder("/a/One"), index: 0, count: 3)
        #expect(!content.canMoveUp)
        #expect(content.canMoveDown)
    }

    @Test func aMiddleRowCanMoveBothWays() {
        let content = row(folder("/a/Two"), index: 1, count: 3)
        #expect(content.canMoveUp)
        #expect(content.canMoveDown)
    }

    @Test func theLastRowCanOnlyMoveUp() {
        let content = row(folder("/a/Three"), index: 2, count: 3)
        #expect(content.canMoveUp)
        #expect(!content.canMoveDown)
    }

    @Test func aSingleRowCannotMove() {
        let content = row(folder("/a/Only"), index: 0, count: 1)
        #expect(!content.canMoveUp)
        #expect(!content.canMoveDown)
    }
}
