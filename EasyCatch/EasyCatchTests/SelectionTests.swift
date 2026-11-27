//
//  SelectionTests.swift
//  EasyCatchTests
//
//  Finder's selection rules (INTERACTION §3 and §4): click, ⌘-click, ⇧-click ranges, ⌘A, Esc, arrow keys, typing,
//  across folders. No views: the rules are pure.
//

import AppKit
import Foundation
import Testing

@testable import EasyCatch

private func u(_ name: String, in folder: String = "/Users/test/Downloads") -> URL {
    URL(fileURLWithPath: folder).appendingPathComponent(name)
}

private func names(_ urls: [URL]) -> [String] { urls.map(\.lastPathComponent) }

struct SelectionTests {
    private let a = u("a.txt"), b = u("b.txt"), c = u("c.txt"), d = u("d.txt"), e = u("e.txt")
    private var visible: [URL] { [a, b, c, d, e] }

    // MARK: Click

    @Test func aPlainClickSelectsOnlyThatFile() {
        var s = Selection()
        s.click(a)
        s.click(c)
        #expect(s.items == [c])
        #expect(s.contains(c) && !s.contains(a))
    }

    @Test func aPlainClickClearsFilesInEveryFolder() {
        var s = Selection()
        let elsewhere = u("x.txt", in: "/Users/test/Desktop")
        s.click(elsewhere)
        s.toggle(a)
        s.click(b)
        #expect(s.items == [b], "Finder: a plain click clears everything everywhere")
    }

    @Test func commandClickAddsAndRemoves() {
        var s = Selection()
        s.click(a)
        s.toggle(c)
        #expect(s.items == [a, c])
        s.toggle(a)
        #expect(s.items == [c])
        s.toggle(a)
        #expect(s.items == [c, a], "kept in the order they were picked")
    }

    @Test func theHoverCircleAddsWithoutAModifierKey() {
        var s = Selection()
        s.toggle(a)
        s.toggle(b)
        #expect(s.items == [a, b])
    }

    // MARK: Range

    @Test func shiftClickSelectsTheRangeFromTheLastClickedFile() {
        var s = Selection()
        s.click(b)
        s.extend(to: d, in: visible)
        #expect(s.items == [b, c, d])
    }

    @Test func aRangeWorksBackwards() {
        var s = Selection()
        s.click(d)
        s.extend(to: b, in: visible)
        #expect(Set(s.items) == [b, c, d])
        #expect(s.focus == b)
    }

    @Test func shiftClickingAgainReplacesTheRangeInsteadOfGrowingIt() {
        var s = Selection()
        s.click(b)
        s.extend(to: e, in: visible)
        #expect(Set(s.items) == [b, c, d, e])
        s.extend(to: c, in: visible)
        #expect(Set(s.items) == [b, c], "the range shrinks back")
        s.extend(to: a, in: visible)
        #expect(Set(s.items) == [a, b], "and can swing past the anchor")
    }

    @Test func aRangeKeepsFilesPickedBeforeItWithCommandClick() {
        var s = Selection()
        let elsewhere = u("x.txt", in: "/Users/test/Desktop")
        s.toggle(elsewhere)
        s.toggle(b)
        s.extend(to: d, in: visible)
        #expect(Set(s.items) == [elsewhere, b, c, d])
        s.extend(to: b, in: visible)
        #expect(Set(s.items) == [elsewhere, b])
    }

    @Test func aRangeStaysInsideOneFolder() {
        var s = Selection()
        let elsewhere = u("x.txt", in: "/Users/test/Desktop")
        s.click(elsewhere)
        s.extend(to: c, in: visible)  // the anchor isn't in this folder
        #expect(s.items == [c], "with no anchor in this folder a ⇧-click is a plain click")
    }

    @Test func shiftClickWithNothingSelectedIsAPlainClick() {
        var s = Selection()
        s.extend(to: c, in: visible)
        #expect(s.items == [c])
    }

    // MARK: Select all, clear

    @Test func selectAllAddsToWhatIsSelectedInOtherFolders() {
        var s = Selection()
        let elsewhere = u("x.txt", in: "/Users/test/Desktop")
        s.click(elsewhere)
        s.selectAll(visible)
        #expect(s.items == [elsewhere, a, b, c, d, e])
        #expect(s.count == 6)
    }

    @Test func selectAllDoesNotDuplicateWhatIsAlreadySelected() {
        var s = Selection()
        s.click(c)
        s.selectAll(visible)
        #expect(s.items == [c, a, b, d, e])
    }

    @Test func clearEmptiesEveryFolder() {
        var s = Selection()
        s.click(a)
        s.toggle(u("x.txt", in: "/Users/test/Desktop"))
        s.clear()
        #expect(s.isEmpty)
        #expect(s.anchor == nil && s.focus == nil)
    }

    @Test func aClickOnEmptySpaceClearsOnlyThisFolder() {
        var s = Selection()
        let elsewhere = u("x.txt", in: "/Users/test/Desktop")
        s.click(elsewhere)
        s.toggle(a)
        s.toggle(b)
        s.clear(visible: visible)
        #expect(s.items == [elsewhere])
    }

    // MARK: Across folders

    @Test func theCountAndTheNumberOfFolders() {
        var s = Selection()
        #expect(s.folderCount == 0)
        s.click(a)
        s.toggle(b)
        #expect(s.folderCount == 1)
        s.toggle(u("x.txt", in: "/Users/test/Desktop"))
        s.toggle(u("y.txt", in: "/Users/test/Desktop"))
        #expect(s.count == 4)
        #expect(s.folderCount == 2)
    }

    @Test func foldersWrittenTwoWaysCountOnce() {
        var s = Selection()
        s.click(u("a.txt", in: "/Users/test/Downloads"))
        s.toggle(u("b.txt", in: "/Users/test/./Downloads/"))
        #expect(s.folderCount == 1)
    }

    // MARK: Keeping it true

    @Test func vanishedFilesLeaveTheSelection() {
        var s = Selection()
        s.click(a)
        s.toggle(b)
        s.toggle(c)
        s.prune { $0 == b }
        #expect(s.items == [a, c])
        s.prune { _ in false }
        #expect(s.items == [a, c])
    }

    @Test func filesInARemovedFolderLeaveTheSelection() {
        let desktop = u("f.png", in: "/Users/test/Desktop")
        var s = Selection()
        s.click(a)
        s.toggle(desktop)
        s.toggle(b)
        s.keepOnly(inFolders: [URL(fileURLWithPath: "/Users/test/Downloads", isDirectory: true)])
        #expect(s.items == [a, b])
        #expect(s.folderCount == 1)
    }

    @Test func keepingEveryFolderChangesNothing() {
        let desktop = u("f.png", in: "/Users/test/Desktop")
        var s = Selection()
        s.click(a)
        s.toggle(desktop)
        s.keepOnly(inFolders: [
            URL(fileURLWithPath: "/Users/test/./Desktop/", isDirectory: true),
            URL(fileURLWithPath: "/Users/test/Downloads", isDirectory: true),
        ])
        #expect(s.items == [a, desktop])
    }

    @Test func removingTheLastFolderEmptiesTheSelectionAndForgetsTheAnchor() {
        var s = Selection()
        s.click(a)
        s.toggle(b)
        s.keepOnly(inFolders: [])
        #expect(s.isEmpty)
        #expect(s.anchor == nil)
        #expect(s.focus == nil)
    }

    @Test func pruningTheAnchorOrFocusForgetsThem() {
        var s = Selection()
        s.click(a)
        s.prune { $0 == a }
        #expect(s.isEmpty)
        #expect(s.anchor == nil && s.focus == nil)
    }

    @Test func aRangeStillShrinksCorrectlyAfterAFileVanished() {
        var s = Selection()
        s.click(a)
        s.extend(to: e, in: visible)
        s.prune { $0 == c }
        s.extend(to: b, in: [a, b, d, e])
        #expect(Set(s.items) == [a, b])
    }
}

struct NavigationTests {
    private let a = u("a"), b = u("b"), c = u("c"), d = u("d"), e = u("e"), f = u("f"), g = u("g")
    /// A grid of 3 columns: a b c / d e f / g
    private var grid: [[URL]] { [[a, b, c], [d, e, f], [g]] }
    /// A list: one file per row.
    private var list: [[URL]] { [[a], [b], [c], [d]] }

    @Test func rightAndLeftStepThroughTheFilesInOrder() {
        #expect(Navigation.target(from: a, .right, rows: grid) == b)
        #expect(Navigation.target(from: c, .right, rows: grid) == d, "wraps to the next row")
        #expect(Navigation.target(from: d, .left, rows: grid) == c, "and back")
    }

    @Test func nothingMovesPastTheEnds() {
        #expect(Navigation.target(from: g, .right, rows: grid) == nil)
        #expect(Navigation.target(from: a, .left, rows: grid) == nil)
        #expect(Navigation.target(from: a, .up, rows: grid) == nil)
        #expect(Navigation.target(from: g, .down, rows: grid) == nil)
    }

    @Test func upAndDownKeepTheColumn() {
        #expect(Navigation.target(from: b, .down, rows: grid) == e)
        #expect(Navigation.target(from: e, .up, rows: grid) == b)
        #expect(Navigation.target(from: c, .down, rows: grid) == f)
    }

    @Test func aShorterRowGivesItsLastTile() {
        #expect(Navigation.target(from: f, .down, rows: grid) == g)
        #expect(Navigation.target(from: e, .down, rows: grid) == g)
    }

    @Test func inTheListUpAndDownMoveOneRowAndSidewaysDoNothing() {
        #expect(Navigation.target(from: b, .down, rows: list) == c)
        #expect(Navigation.target(from: b, .up, rows: list) == a)
        #expect(Navigation.target(from: b, .left, rows: list, isList: true) == nil)
        #expect(Navigation.target(from: b, .right, rows: list, isList: true) == nil)
    }

    /// Found by the whole-branch review (2026-11-27): a grid whose date groups hold one file each has rows of one
    /// tile, the same shape as the list. Left and right must still step through the files in order.
    @Test func inTheGridLeftAndRightStillWorkWhenEveryDateGroupHoldsOneFile() {
        let rows = [[a], [b], [c]]
        #expect(Navigation.target(from: a, .right, rows: rows) == b)
        #expect(Navigation.target(from: c, .left, rows: rows) == b)
        #expect(Navigation.target(from: c, .right, rows: rows) == nil, "nothing after the last file")
        #expect(Navigation.target(from: a, .left, rows: rows) == nil, "nothing before the first file")
        #expect(Navigation.target(from: a, .down, rows: rows) == b, "up and down are unchanged")
    }

    @Test func rowsRestartInEveryDateGroupSoUpAndDownCrossGroups() {
        // Today: a b / Yesterday: c d e (3 columns)
        let rows = Navigation.rows(of: [a, b], columns: 3) + Navigation.rows(of: [c, d, e], columns: 3)
        #expect(Navigation.target(from: b, .down, rows: rows) == d)
        #expect(Navigation.target(from: e, .up, rows: rows) == b, "the row above is shorter: its last tile")
    }

    @Test func withNothingFocusedTheKeysStartAtAnEnd() {
        #expect(Navigation.target(from: nil, .down, rows: grid) == a)
        #expect(Navigation.target(from: nil, .right, rows: grid) == a)
        #expect(Navigation.target(from: nil, .up, rows: grid) == g)
        #expect(Navigation.target(from: nil, .left, rows: grid) == g)
    }

    @Test func aFocusThatLeftTheFolderCountsAsNothingFocused() {
        let gone = u("gone")
        #expect(Navigation.target(from: gone, .down, rows: grid) == a)
    }

    @Test func anEmptyFolderHasNowhereToGo() {
        #expect(Navigation.target(from: nil, .down, rows: []) == nil)
        #expect(Navigation.target(from: a, .down, rows: [[]]) == nil)
    }

    @Test func filesAreSplitIntoRows() {
        #expect(
            Navigation.rows(of: [a, b, c, d, e], columns: 2).map { names($0) } == [["a", "b"], ["c", "d"], ["e"]])
        #expect(Navigation.rows(of: [], columns: 4).isEmpty)
        #expect(Navigation.rows(of: [a, b], columns: 0).count == 2, "never divides by zero")
    }
}

struct TypeAheadTests {
    private let items = ["Annual report.pdf", "apple.png", "Banana.txt", "Éclair.md", "notes.txt"].map {
        CatalogItem(url: u($0), name: $0)
    }

    @Test func theFirstFileStartingWithTheLettersIsFound() {
        #expect(TypeAhead.match("b", in: items)?.lastPathComponent == "Banana.txt")
        #expect(TypeAhead.match("a", in: items)?.lastPathComponent == "Annual report.pdf")
        #expect(TypeAhead.match("ap", in: items)?.lastPathComponent == "apple.png")
    }

    @Test func caseAndAccentsAreIgnored() {
        #expect(TypeAhead.match("BAN", in: items)?.lastPathComponent == "Banana.txt")
        #expect(TypeAhead.match("ecl", in: items)?.lastPathComponent == "Éclair.md")
    }

    @Test func onlyTheStartOfTheNameCounts() {
        #expect(TypeAhead.match("report", in: items) == nil)
        #expect(TypeAhead.match("xyz", in: items) == nil)
        #expect(TypeAhead.match("", in: items) == nil)
    }
}

struct SelectionSummaryTests {
    @Test func oneFolderJustSaysHowMany() {
        #expect(SelectionSummary.title(count: 1, folders: 1) == "1 selected")
        #expect(SelectionSummary.title(count: 3, folders: 1) == "3 selected")
    }

    @Test func severalFoldersSayHowManyTooAsInTheDesign() {
        #expect(SelectionSummary.title(count: 3, folders: 2) == "3 selected in 2 folders")
        #expect(SelectionSummary.title(count: 12, folders: 4) == "12 selected in 4 folders")
    }
}

@MainActor
struct SelectionModelTests {
    private let a = u("a.txt"), b = u("b.txt"), c = u("c.txt"), d = u("d.txt")
    private var rows: [[URL]] { [[a, b], [c, d]] }
    private var visible: [URL] { [a, b, c, d] }

    @Test func arrowsMoveTheSelectionAndAskTheViewToScroll() {
        let model = SelectionModel()
        model.move(.down, extend: false, rows: rows, visible: visible)
        #expect(model.urls == [a])
        #expect(model.reveal == a)
        model.move(.right, extend: false, rows: rows, visible: visible)
        #expect(model.urls == [b])
        model.move(.down, extend: false, rows: rows, visible: visible)
        #expect(model.urls == [d])
    }

    @Test func shiftArrowsExtendTheSelection() {
        let model = SelectionModel()
        model.click(a)
        model.move(.right, extend: true, rows: rows, visible: visible)
        model.move(.down, extend: true, rows: rows, visible: visible)
        #expect(Set(model.urls) == [a, b, c, d])
        model.move(.up, extend: true, rows: rows, visible: visible)
        #expect(Set(model.urls) == [a, b])
    }

    @Test func anArrowAtTheEdgeChangesNothing() {
        let model = SelectionModel()
        model.click(a)
        model.move(.up, extend: false, rows: rows, visible: visible)
        #expect(model.urls == [a])
    }

    @Test func typingSelectsAndLettersJoinWithinASecond() {
        let model = SelectionModel()
        let items = ["alpha", "apple", "banana"].map { CatalogItem(url: u($0), name: $0) }
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        model.type("a", in: items, now: start)
        #expect(model.urls == [u("alpha")])
        model.type("p", in: items, now: start.addingTimeInterval(0.4))
        #expect(model.urls == [u("apple")], "'a' then 'p' is 'ap'")
        model.type("b", in: items, now: start.addingTimeInterval(2))
        #expect(model.urls == [u("banana")], "after a pause the letters start again")
    }

    @Test func typingLettersThatMatchNothingKeepsTheSelection() {
        let model = SelectionModel()
        let items = [CatalogItem(url: u("alpha"), name: "alpha")]
        model.click(u("alpha"))
        model.type("z", in: items)
        #expect(model.urls == [u("alpha")])
    }
}

@MainActor
struct ClipboardTests {
    /// A private clipboard, so the tests never touch the real one.
    private func makeBoard() -> NSPasteboard {
        NSPasteboard(name: NSPasteboard.Name("easycatch-test-\(UUID().uuidString)"))
    }

    @Test func oneFileURLPerFileInTheOrderSelected() throws {
        let board = makeBoard()
        defer { board.releaseGlobally() }
        let files = [u("b.txt"), u("a.txt", in: "/Users/test/Desktop")]
        #expect(Clipboard.copy(files, to: board))

        let items = try #require(board.pasteboardItems)
        #expect(items.count == 2)
        #expect(
            items.compactMap { $0.string(forType: .fileURL) }.compactMap { URL(string: $0)?.lastPathComponent } == [
                "b.txt", "a.txt",
            ])
        #expect(items.allSatisfy { $0.types.contains(.fileURL) })
    }

    @Test func copyingReplacesWhatWasThere() {
        let board = makeBoard()
        defer { board.releaseGlobally() }
        board.clearContents()
        board.setString("old text", forType: .string)
        #expect(Clipboard.copy([u("a.txt")], to: board))
        #expect(board.string(forType: .string) == nil)
        #expect(board.pasteboardItems?.count == 1)
    }

    @Test func copyingNothingLeavesTheClipboardAlone() {
        let board = makeBoard()
        defer { board.releaseGlobally() }
        board.clearContents()
        board.setString("keep me", forType: .string)
        #expect(!Clipboard.copy([], to: board))
        #expect(board.string(forType: .string) == "keep me")
    }
}
