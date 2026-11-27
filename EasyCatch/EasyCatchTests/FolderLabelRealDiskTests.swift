//
//  FolderLabelRealDiskTests.swift
//  EasyCatchTests
//
//  The user's own name for a folder, against real folders and real security-scoped bookmarks (no fake): the label
//  must survive the folder being renamed in Finder. Found by Akhil's hand test (2026-11-25).
//

import Foundation
import Testing

@testable import EasyCatch

@MainActor
struct FolderLabelRealDiskTests {
    @Test func aLabelSurvivesARenameOnDisk() throws {
        let temp = try TempFolder()
        let original = try temp.folder("Projects")
        let store = FolderStore(fileURL: temp.url.appendingPathComponent("folders.json"))
        try store.add(original)
        let id = store.folders[0].id

        store.rename(id, to: "Work")
        #expect(store.folders[0].name == "Work")

        let renamed = temp.url.appendingPathComponent("Projects 2026", isDirectory: true)
        try FileManager.default.moveItem(at: original, to: renamed)
        store.refresh()

        #expect(store.folders[0].status == .available)
        #expect(store.folders[0].ownName == "Projects 2026")
        #expect(store.folders[0].record.label == "Work")
        #expect(store.folders[0].name == "Work")

        let again = FolderStore(fileURL: temp.url.appendingPathComponent("folders.json"))
        #expect(again.folders[0].name == "Work")
    }
}
