//
//  DragTests.swift
//  EasyCatchTests
//
//  The Drag layer's rules (INTERACTION §5, decisions 26 and 31): each drag gives one "started" and one "ended", only a
//  drag that ends with an operation other than cancel counts as dropped, and picking up a file follows Finder's rule.
//  No views: dragging itself is checked by hand.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ name: String, in folder: String = "/Users/test/Downloads") -> URL {
    URL(fileURLWithPath: folder).appendingPathComponent(name)
}

struct DragTrackerTests {
    private let files = [u("a.txt"), u("b.txt", in: "/Users/test/Desktop")]

    @Test func aDropGivesOneStartAndOneEnd() {
        var t = DragTracker<Int>()
        #expect(t.update(1, .began(files)) == .started(files))
        #expect(t.update(1, .moved) == nil)
        #expect(t.update(1, .ended(dropped: true)) == .ended(dropped: true))
    }

    @Test func aCancelledDragEndsWithoutADrop() {
        var t = DragTracker<Int>()
        _ = t.update(1, .began(files))
        #expect(t.update(1, .ended(dropped: false)) == .ended(dropped: false))
    }

    /// Spike 1: "data transfer completed" arrives at pick-up, also on drags that are then cancelled.
    @Test func theDataTransferIsNeverADrop() {
        var t = DragTracker<Int>()
        _ = t.update(1, .began(files))
        #expect(t.update(1, .transferred) == nil)
        #expect(t.update(1, .ended(dropped: false)) == .ended(dropped: false))
    }

    @Test func repeatedPhasesSendEachEventOnce() {
        var t = DragTracker<Int>()
        _ = t.update(1, .began(files))
        #expect(t.update(1, .began(files)) == nil)
        _ = t.update(1, .ended(dropped: true))
        #expect(t.update(1, .ended(dropped: true)) == nil)
        #expect(t.update(1, .began(files)) == nil)
    }

    @Test func theNextDragStartsAgain() {
        var t = DragTracker<Int>()
        _ = t.update(1, .began(files))
        _ = t.update(1, .ended(dropped: true))
        #expect(t.update(2, .began([files[0]])) == .started([files[0]]))
        #expect(t.update(2, .ended(dropped: false)) == .ended(dropped: false))
    }

    /// If the start was never reported, the end still counts, so a drop is not missed.
    @Test func anEndWithoutAStartStillCounts() {
        var t = DragTracker<Int>()
        #expect(t.update(1, .ended(dropped: true)) == .ended(dropped: true))
    }
}

struct DragSelectionTests {
    private let a = u("a.txt"), b = u("b.txt"), c = u("c.txt")
    private let elsewhere = u("x.txt", in: "/Users/test/Desktop")

    @Test func draggingSelectedFilesKeepsTheSelection() {
        var s = Selection()
        s.click(a)
        s.toggle(elsewhere)
        s.toggle(b)
        let before = s
        s.beginDrag([a, elsewhere, b])
        #expect(s == before)
    }

    @Test func draggingOneSelectedFileKeepsTheWholeSelection() {
        var s = Selection()
        s.click(a)
        s.toggle(elsewhere)
        s.beginDrag([a])
        #expect(s.items == [a, elsewhere])
    }

    @Test func draggingAFileThatIsNotSelectedMakesItTheSelection() {
        var s = Selection()
        s.click(a)
        s.toggle(elsewhere)
        s.beginDrag([c])
        #expect(s.items == [c])
        #expect(s.anchor == c && s.focus == c)
    }

    @Test func afterADragOfAnUnselectedFileShiftClickStartsFromIt() {
        var s = Selection()
        s.click(a)
        s.beginDrag([c])
        s.extend(to: b, in: [a, b, c])
        #expect(Set(s.items) == [b, c])
    }

    @Test func anEmptyDragChangesNothing() {
        var s = Selection()
        s.click(a)
        let before = s
        s.beginDrag([])
        #expect(s == before)
    }
}
