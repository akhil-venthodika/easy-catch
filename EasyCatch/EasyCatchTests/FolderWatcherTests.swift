//
//  FolderWatcherTests.swift
//  EasyCatchTests
//
//  The real dispatch-source watcher on a real temporary folder (spike 5, decision 29, done criterion 6).
//

import Foundation
import Testing

@testable import EasyCatch

struct WatcherDidNotStart: Error {}

@MainActor
struct FolderWatcherTests {
    let temp: TempFolder

    init() throws { temp = try TempFolder() }

    /// Counts what a watcher reports.
    @MainActor
    final class Counts {
        var changes = 0
        var lost = 0
    }

    private func watch(throttle: TimeInterval = 0.05) throws -> (FolderWatcher, Counts) {
        let counts = Counts()
        guard
            let watcher = FolderWatcher(
                folder: temp.url, throttle: throttle, onChange: { counts.changes += 1 }, onLost: { counts.lost += 1 })
        else { throw WatcherDidNotStart() }
        return (watcher, counts)
    }

    @Test func aNewFileIsReportedWithinTwoSeconds() async throws {
        let (watcher, counts) = try watch(throttle: 0.15)
        defer { watcher.stop() }
        let started = ContinuousClock.now
        try temp.file("download.pdf")
        #expect(await waitUntil { counts.changes >= 1 })
        #expect(ContinuousClock.now - started < .seconds(2))
    }

    @Test func aRemovedFileIsReported() async throws {
        let file = try temp.file("gone.txt")
        let (watcher, counts) = try watch()
        defer { watcher.stop() }
        try FileManager.default.removeItem(at: file)
        #expect(await waitUntil { counts.changes >= 1 })
    }

    @Test func aRenamedFileIsReported() async throws {
        let file = try temp.file("before.txt")
        let (watcher, counts) = try watch()
        defer { watcher.stop() }
        try FileManager.default.moveItem(at: file, to: temp.url.appendingPathComponent("after.txt"))
        #expect(await waitUntil { counts.changes >= 1 })
    }

    @Test func aBurstOfFilesIsReportedAsFewChanges() async throws {
        let (watcher, counts) = try watch(throttle: 0.15)
        defer { watcher.stop() }
        for index in 0..<200 { try temp.file("burst \(index).txt") }
        #expect(await waitUntil { counts.changes >= 1 })
        try await Task.sleep(for: .milliseconds(600))
        #expect(counts.changes >= 1)
        #expect(counts.changes <= 5, "200 files in a moment should not mean 200 rescans (got \(counts.changes))")
    }

    @Test func stoppingEndsTheReports() async throws {
        let (watcher, counts) = try watch()
        watcher.stop()
        try temp.file("after stop.txt")
        try await Task.sleep(for: .milliseconds(400))
        #expect(counts.changes == 0)
    }

    @Test func renamingTheFolderMeansLostAndTheWatcherStops() async throws {
        let (watcher, counts) = try watch()
        defer { watcher.stop() }
        let moved = temp.url.deletingLastPathComponent().appendingPathComponent("renamed-\(UUID().uuidString)")
        try FileManager.default.moveItem(at: temp.url, to: moved)
        defer { try? FileManager.default.moveItem(at: moved, to: temp.url) }

        #expect(await waitUntil { counts.lost >= 1 })
        // The old watcher follows the old place: later changes inside the moved folder must not be reported.
        let before = counts.changes
        try Data("x".utf8).write(to: moved.appendingPathComponent("late.txt"))
        try await Task.sleep(for: .milliseconds(400))
        #expect(counts.lost == 1)
        #expect(counts.changes == before)
    }

    @Test func deletingTheFolderMeansLost() async throws {
        let (watcher, counts) = try watch()
        defer { watcher.stop() }
        try FileManager.default.removeItem(at: temp.url)
        #expect(await waitUntil { counts.lost >= 1 })
    }

    @Test func aFolderThatDoesNotExistCantBeWatched() {
        let missing = temp.url.appendingPathComponent("nope", isDirectory: true)
        #expect(FolderWatcher(folder: missing, onChange: {}, onLost: {}) == nil)
    }
}
