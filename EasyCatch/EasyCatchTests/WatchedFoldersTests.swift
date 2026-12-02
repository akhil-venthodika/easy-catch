//
//  WatchedFoldersTests.swift
//  EasyCatchTests
//
//  Which folders the Catalog watches (decision 54).
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ path: String) -> URL { URL(fileURLWithPath: path) }

struct WatchedFoldersTests {
    private let downloads = u("/Users/test/Downloads")
    private let desktop = u("/Users/test/Desktop")
    private let shoot = u("/Users/test/Downloads/Client work/Brand shoot")

    private func paths(_ urls: [URL]) -> [String] { urls.map(FolderPath.path) }

    @Test func theListedFoldersAreAlwaysWatched() {
        let watched = WatchedFolders.make(listed: [downloads, desktop], showing: nil, selected: [])
        #expect(paths(watched) == ["/Users/test/Downloads", "/Users/test/Desktop"])
    }

    @Test func theFolderShownIsWatchedToo() {
        let watched = WatchedFolders.make(listed: [downloads], showing: shoot, selected: [])
        #expect(paths(watched) == ["/Users/test/Downloads", "/Users/test/Downloads/Client work/Brand shoot"])
    }

    @Test func theFolderOfEachSelectedFileIsWatchedSoADeletedFileLeavesTheSelection() {
        let watched = WatchedFolders.make(
            listed: [downloads], showing: nil, selected: [shoot.appendingPathComponent("a.png")])
        #expect(paths(watched) == ["/Users/test/Downloads", "/Users/test/Downloads/Client work/Brand shoot"])
    }

    @Test func aFolderIsWatchedOnceHoweverManyReasonsItHas() {
        let watched = WatchedFolders.make(
            listed: [downloads], showing: downloads,
            selected: [
                u("/Users/test/Downloads/a.png"), shoot.appendingPathComponent("a.png"),
                shoot.appendingPathComponent("b.png"),
            ])
        #expect(paths(watched) == ["/Users/test/Downloads", "/Users/test/Downloads/Client work/Brand shoot"])
    }

    @Test func slashesAndDotsDoNotMakeTheSameFolderTwo() {
        let watched = WatchedFolders.make(
            listed: [u("/Users/test/Downloads/")], showing: u("/Users/test/./Downloads"), selected: [])
        #expect(watched.count == 1)
    }

    @Test func aFolderNothingPointsToIsNotWatched() {
        // Where you were before: neither listed, shown nor holding a selected file.
        let watched = WatchedFolders.make(listed: [downloads], showing: shoot, selected: [])
        #expect(!paths(watched).contains("/Users/test/Downloads/Client work"))
    }
}
