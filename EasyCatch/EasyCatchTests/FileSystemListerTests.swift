//
//  FileSystemListerTests.swift
//  EasyCatchTests
//
//  The real lister against a real temporary folder.
//

import Foundation
import Testing
import UniformTypeIdentifiers

@testable import EasyCatch

@MainActor
struct FileSystemListerTests {
    let temp: TempFolder

    init() throws { temp = try TempFolder() }

    private func list() throws -> [CatalogItem] {
        try FileSystemLister().items(in: temp.url)
    }

    @Test func listsVisibleFilesAndFoldersWithTheirDetails() throws {
        try temp.file("a.txt", contents: "12345")
        try temp.file("Report.pdf")
        try temp.folder("Sub")

        let items = try list().sorted(by: .init(key: .name, order: .ascending))
        #expect(items.map(\.name) == ["a.txt", "Report.pdf", "Sub"])

        let text = items[0]
        #expect(text.size == 5)
        #expect(!text.isFolder)
        #expect(text.contentType?.conforms(to: .plainText) == true)
        #expect(!text.kind.isEmpty)

        let sub = items[2]
        #expect(sub.isFolder)
        #expect(sub.size == nil)
    }

    @Test func leavesOutHiddenFilesAndPartialDownloads() throws {
        try temp.file("keep.txt")
        try temp.file(".hidden")
        try temp.file(".DS_Store")
        try temp.file("Unconfirmed 123456.crdownload")
        try temp.file(".com.google.Chrome.hKbjNc")
        try temp.file("video.mp4.part")
        try temp.folder("safari.zip.download")

        #expect(try list().map(\.name) == ["keep.txt"])
    }

    @Test func leavesOutFilesFlaggedHiddenByTheSystem() throws {
        let flagged = try temp.file("flagged.txt")
        try temp.file("plain.txt")
        var values = URLResourceValues()
        values.isHidden = true
        var url = flagged
        try url.setResourceValues(values)

        #expect(try list().map(\.name) == ["plain.txt"])
    }

    @Test func doesNotLookInsideSubfolders() throws {
        let sub = try temp.folder("Sub")
        try Data("x".utf8).write(to: sub.appendingPathComponent("inner.txt"))
        #expect(try list().map(\.name) == ["Sub"])
    }

    @Test func readsTheModifiedDate() throws {
        let file = try temp.file("dated.txt")
        let wanted = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: wanted], ofItemAtPath: file.path)

        let item = try #require(list().first)
        #expect(abs(item.dateModified.timeIntervalSince(wanted)) < 1)
    }

    @Test func dateAddedIsSetForEveryItem() throws {
        try temp.file("new.txt")
        let item = try #require(list().first)
        #expect(item.dateAdded != .distantPast)
        #expect(abs(item.dateAdded.timeIntervalSinceNow) < 60)
    }

    @Test func aFolderOnDiskThatIsAnAppCountsAsAFile() throws {
        try temp.folder("Thing.app")
        let item = try #require(list().first)
        #expect(!item.isFolder)
    }

    @Test func anEmptyFolderGivesNoItems() throws {
        #expect(try list().isEmpty)
    }

    @Test func aMissingFolderThrows() {
        let gone = temp.url.appendingPathComponent("not there", isDirectory: true)
        #expect(throws: (any Error).self) { try FileSystemLister().items(in: gone) }
    }

    @Test func hundredsOfFilesAreAllListed() throws {
        for index in 0..<300 { try temp.file("file \(index).txt") }
        #expect(try list().count == 300)
    }
}
