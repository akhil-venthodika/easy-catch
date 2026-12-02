//
//  FolderPathTests.swift
//  EasyCatchTests
//
//  Where a file or folder sits inside another one (decision 54). No disk: only paths.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ path: String) -> URL { URL(fileURLWithPath: path) }

struct FolderPathTests {
    private let downloads = u("/Users/test/Downloads")

    // MARK: isInside

    @Test func aFileDirectlyInsideIsInside() {
        #expect(FolderPath.isInside(u("/Users/test/Downloads/a.png"), downloads))
    }

    @Test func aFileDeepInsideIsInside() {
        #expect(FolderPath.isInside(u("/Users/test/Downloads/Client work/Brand shoot/Final selects/a.png"), downloads))
    }

    @Test func aFolderIsNotInsideItself() {
        #expect(!FolderPath.isInside(downloads, downloads))
        #expect(!FolderPath.isInside(u("/Users/test/Downloads/"), downloads))
    }

    @Test func aFolderWithTheSamePrefixIsNotInside() {
        #expect(!FolderPath.isInside(u("/Users/test/Downloads2/a.png"), downloads))
        #expect(!FolderPath.isInside(u("/Users/test/Downloads-old/a.png"), downloads))
    }

    @Test func theFolderAboveIsNotInside() {
        #expect(!FolderPath.isInside(u("/Users/test"), downloads))
        #expect(!FolderPath.isInside(u("/Users/test/a.png"), downloads))
    }

    @Test func dotsAndTrailingSlashesAreIgnored() {
        #expect(FolderPath.isInside(u("/Users/test/./Downloads/../Downloads/a.png"), u("/Users/test/Downloads/")))
    }

    @Test func everythingIsInsideTheRoot() {
        #expect(FolderPath.isInside(u("/Users"), u("/")))
        #expect(!FolderPath.isInside(u("/"), u("/")))
    }

    // MARK: names

    @Test func theNamesToWalkDownToAFolder() {
        let target = u("/Users/test/Downloads/Client work/Brand shoot")
        #expect(FolderPath.names(from: downloads, to: target) == ["Client work", "Brand shoot"])
    }

    @Test func theSameFolderNeedsNoSteps() {
        #expect(FolderPath.names(from: downloads, to: u("/Users/test/Downloads/")) == [])
    }

    @Test func aFolderOutsideHasNoWay() {
        #expect(FolderPath.names(from: downloads, to: u("/Users/test/Desktop")) == nil)
        #expect(FolderPath.names(from: downloads, to: u("/Users/test/Downloads2/x")) == nil)
        #expect(FolderPath.names(from: downloads, to: u("/Users/test")) == nil)
    }

    @Test func namesWithSpacesAndUmlautsSurvive() {
        let target = u("/Users/test/Downloads/Folder with spaces & ü/Inner")
        #expect(FolderPath.names(from: downloads, to: target) == ["Folder with spaces & ü", "Inner"])
    }
}
