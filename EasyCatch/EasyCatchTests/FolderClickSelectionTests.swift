//
//  FolderClickSelectionTests.swift
//  EasyCatchTests
//
//  Going into a folder with a double-click must not wipe out what you gathered (decision 54, Akhil's hand test
//  2026-12-01): the first click replaces the selection as in Finder, and the double-click gives it back. The code
//  review of 2026-12-02 added that it only does so for the same folder, soon after. Also: selected files in a folder
//  that was deleted behind the app's back leave the selection.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ path: String) -> URL { URL(fileURLWithPath: path) }

@MainActor
struct FolderClickSelectionTests {
    private let note = u("/Users/test/Notes/note-1.txt")
    private let other = u("/Users/test/Notes/note-2.txt")
    private let inner = u("/Users/test/Notes/Inner")
    private let elsewhere = u("/Users/test/Notes/Elsewhere")
    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    @Test func aPlainClickOnAFolderReplacesTheSelectionAsInFinder() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        #expect(model.urls == [inner])
    }

    @Test func aDoubleClickGivesTheSelectionBack() {
        let model = SelectionModel()
        model.click(note)
        model.toggle(other)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(inner, now: t0 + 0.3)
        #expect(model.urls == [note, other])
    }

    @Test func theFocusAndAnchorComeBackToo() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(inner, now: t0 + 0.3)
        #expect(model.selection.focus == note)
        #expect(model.selection.anchor == note)
    }

    @Test func givingBackWithNothingRememberedChangesNothing() {
        let model = SelectionModel()
        model.click(note)
        model.restoreBeforeFolderClick(inner, now: t0)
        #expect(model.urls == [note])
    }

    @Test func itIsGivenBackOnlyOnce() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(inner, now: t0 + 0.3)
        model.click(other)
        model.restoreBeforeFolderClick(inner, now: t0 + 0.4)
        #expect(model.urls == [other])
    }

    @Test func theLatestClickIsTheOneRemembered() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.rememberBeforeFolderClick(elsewhere, now: t0 + 5)  // a later click, on another folder
        model.click(elsewhere)
        model.restoreBeforeFolderClick(elsewhere, now: t0 + 5.3)
        #expect(model.urls == [inner])
    }

    @Test func anEmptySelectionIsGivenBackEmpty() {
        let model = SelectionModel()
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(inner, now: t0 + 0.3)
        #expect(model.isEmpty)
    }

    // MARK: Found by the code review (2026-12-02): a stale or foreign snapshot must not come back

    @Test func aDoubleClickOnAnotherFolderDoesNotBringBackAnOldSelection() {
        // A plain click on `inner` saved {note}. Later the user gathered more and ⌘-double-clicks `elsewhere`, which
        // never remembered anything: the old {note} must not come back.
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.toggle(other)
        model.restoreBeforeFolderClick(elsewhere, now: t0 + 0.3)
        #expect(model.urls == [inner, other])
    }

    @Test func aSnapshotFromLongAgoDoesNotComeBack() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(inner, now: t0 + SelectionModel.folderClickWindow + 1)
        #expect(model.urls == [inner])
    }

    @Test func aMismatchedAttemptAlsoThrowsTheSnapshotAway() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(inner, now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(elsewhere, now: t0 + 0.3)
        model.restoreBeforeFolderClick(inner, now: t0 + 0.4)  // too late: it is gone
        #expect(model.urls == [inner])
    }

    @Test func theSameFolderWrittenWithASlashOrDotsStillMatches() {
        let model = SelectionModel()
        model.click(note)
        model.rememberBeforeFolderClick(u("/Users/test/Notes/Inner/"), now: t0)
        model.click(inner)
        model.restoreBeforeFolderClick(u("/Users/test/./Notes/Inner"), now: t0 + 0.3)
        #expect(model.urls == [note])
    }

    // MARK: Selected files in a folder that is gone

    private let gone = u("/Users/test/Fonts/a.ttf")
    private let alsoGone = u("/Users/test/Fonts/b.ttf")
    private let safe = u("/Users/test/Notes/note-1.txt")
    private func parent(_ file: URL) -> String { FolderPath.path(file.deletingLastPathComponent()) }

    @Test func filesInAFolderThatFailedToListAndIsNotOnDiskLeaveTheSelection() {
        let model = SelectionModel()
        model.click(gone)
        model.toggle(alsoGone)
        model.toggle(safe)
        model.pruneFilesInMissingFolders(
            unreadable: { FolderPath.path($0) == "/Users/test/Fonts" }, exists: { _ in false })
        #expect(model.urls == [safe])
    }

    @Test func aFolderThatExistsButCannotBeReadKeepsItsSelectedFiles() {
        let model = SelectionModel()
        model.click(gone)
        model.pruneFilesInMissingFolders(unreadable: { _ in true }, exists: { _ in true })
        #expect(model.urls == [gone])
    }

    @Test func aFolderThatListedFineIsNeverPrunedEvenIfTheDiskCheckSaysNo() {
        let model = SelectionModel()
        model.click(gone)
        model.pruneFilesInMissingFolders(unreadable: { _ in false }, exists: { _ in false })
        #expect(model.urls == [gone])
    }

    @Test func prunedFilesForgetTheAnchorAndFocus() {
        let model = SelectionModel()
        model.click(gone)
        model.pruneFilesInMissingFolders(unreadable: { _ in true }, exists: { _ in false })
        #expect(model.isEmpty)
        #expect(model.selection.anchor == nil)
        #expect(model.selection.focus == nil)
    }

    @Test func theOtherFoldersAreAskedAboutByTheirOwnPath() {
        let model = SelectionModel()
        model.click(gone)
        model.toggle(safe)
        var asked: [String] = []
        model.pruneFilesInMissingFolders(
            unreadable: {
                asked.append(FolderPath.path($0))
                return false
            }, exists: { _ in true })
        #expect(Set(asked) == ["/Users/test/Fonts", "/Users/test/Notes"])
    }
}
