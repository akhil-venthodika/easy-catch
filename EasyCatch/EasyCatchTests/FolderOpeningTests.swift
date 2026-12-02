//
//  FolderOpeningTests.swift
//  EasyCatchTests
//
//  When Return or ⌘↓ goes into a folder (decision 54): exactly one item selected, and it is a real folder.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ path: String) -> URL { URL(fileURLWithPath: path) }

struct FolderOpeningTests {
    private let folder = CatalogItem(url: u("/Users/test/Downloads/Client work"), isFolder: true)
    private let other = CatalogItem(url: u("/Users/test/Downloads/Invoices"), isFolder: true)
    private let file = CatalogItem(url: u("/Users/test/Downloads/a.png"))
    /// An app or a Keynote file: a folder on disk, a file for the panel (decision 38).
    private let package = CatalogItem(url: u("/Users/test/Downloads/Calculator.app"), isFolder: false)

    @Test func oneSelectedFolderCanBeEntered() {
        #expect(FolderOpening.target(selected: [folder.url], items: [file, folder]) == folder.url)
    }

    @Test func oneSelectedFileCannot() {
        #expect(FolderOpening.target(selected: [file.url], items: [file, folder]) == nil)
    }

    @Test func aPackageIsAFile() {
        #expect(FolderOpening.target(selected: [package.url], items: [package]) == nil)
    }

    @Test func severalSelectedItemsCannotEvenIfTheyAreFolders() {
        #expect(FolderOpening.target(selected: [folder.url, other.url], items: [folder, other]) == nil)
        #expect(FolderOpening.target(selected: [folder.url, file.url], items: [folder, file]) == nil)
    }

    @Test func nothingSelectedCannot() {
        #expect(FolderOpening.target(selected: [], items: [folder]) == nil)
    }

    @Test func aSelectedFolderThatIsNotShownHereCannot() {
        // Selected in another folder: Return acts on what the panel shows.
        #expect(FolderOpening.target(selected: [other.url], items: [file, folder]) == nil)
    }
}
