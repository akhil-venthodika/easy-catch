//
//  PreviewTests.swift
//  EasyCatchTests
//
//  The preview card's rules: which file it shows, how it opens, follows the selection, closes, and steps with the pager.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ name: String) -> URL { URL(fileURLWithPath: "/Users/test/Downloads").appendingPathComponent(name) }

struct PreviewTargetTests {
    @Test func itShowsTheFileTheKeyboardIsOn() {
        var s = Selection()
        s.click(u("a"))
        s.toggle(u("b"))
        s.toggle(u("c"))
        #expect(PreviewTarget.url(for: s) == u("c"))
    }

    @Test func ifThatFileWasDeselectedItShowsTheFirstSelected() {
        var s = Selection()
        s.click(u("a"))
        s.toggle(u("b"))
        s.toggle(u("b"))  // the keyboard is on b, which is no longer selected
        #expect(PreviewTarget.url(for: s) == u("a"))
    }

    @Test func withNothingSelectedThereIsNothingToShow() {
        #expect(PreviewTarget.url(for: Selection()) == nil)
    }
}

@MainActor
struct PreviewModelTests {
    private func selection(_ names: String...) -> Selection {
        var s = Selection()
        for (index, name) in names.enumerated() { index == 0 ? s.click(u(name)) : s.toggle(u(name)) }
        return s
    }

    @Test func spaceOpensOnTheSelectionAndClosesAgain() {
        let model = PreviewModel()
        #expect(!model.isOpen)
        model.toggle(selection("a"))
        #expect(model.url == u("a"))
        model.toggle(selection("a"))
        #expect(!model.isOpen)
    }

    @Test func spaceWithNothingSelectedDoesNothing() {
        let model = PreviewModel()
        model.toggle(Selection())
        #expect(!model.isOpen)
    }

    @Test func itFollowsTheSelection() {
        let model = PreviewModel()
        model.toggle(selection("a"))
        model.follow(selection("b"))
        #expect(model.url == u("b"))
    }

    @Test func itClosesWhenNothingIsSelectedAnyMore() {
        let model = PreviewModel()
        model.toggle(selection("a"))
        model.follow(Selection())
        #expect(!model.isOpen)
    }

    @Test func followingWhileClosedDoesNotOpenIt() {
        let model = PreviewModel()
        model.follow(selection("a"))
        #expect(!model.isOpen)
    }

    @Test func theRightClickMenuOpensItOnThatFile() {
        let model = PreviewModel()
        model.show(u("z"))
        #expect(model.url == u("z"))
    }
}

struct PreviewPagerTests {
    private let selected = [u("a"), u("b"), u("c")]

    @Test func itSaysWhereTheFileIsInTheSelection() {
        let position = PreviewPager.position(of: u("b"), in: selected)
        #expect(position?.number == 2)
        #expect(position?.count == 3)
    }

    @Test func oneSelectedFileHasNoPager() {
        #expect(PreviewPager.position(of: u("a"), in: [u("a")]) == nil)
    }

    @Test func aFileOutsideTheSelectionHasNoPager() {
        #expect(PreviewPager.position(of: u("z"), in: selected) == nil)
    }

    @Test func stepsForwardAndBackThroughTheSelectionInItsOrder() {
        #expect(PreviewPager.step(from: u("b"), by: 1, in: selected) == u("c"))
        #expect(PreviewPager.step(from: u("b"), by: -1, in: selected) == u("a"))
    }

    @Test func nothingMovesPastTheFirstOrLastFile() {
        #expect(PreviewPager.step(from: u("a"), by: -1, in: selected) == nil)
        #expect(PreviewPager.step(from: u("c"), by: 1, in: selected) == nil)
    }

    @Test func theOrderIsTheOrderTheFilesWerePicked() {
        let picked = [u("c"), u("a"), u("b")]
        #expect(PreviewPager.step(from: u("c"), by: 1, in: picked) == u("a"))
    }

    @Test func oneSelectedFileCannotStep() {
        #expect(PreviewPager.step(from: u("a"), by: 1, in: [u("a")]) == nil)
    }
}

@MainActor
struct PreviewStepTests {
    private let selected = [u("a"), u("b"), u("c")]

    @Test func steppingMovesThePreviewAndLeavesTheSelectionAlone() {
        let model = PreviewModel()
        model.show(u("a"))
        #expect(model.step(1, in: selected))
        #expect(model.url == u("b"))
        #expect(model.step(1, in: selected))
        #expect(model.url == u("c"))
    }

    @Test func atTheEndItStaysAndSaysSo() {
        let model = PreviewModel()
        model.show(u("c"))
        #expect(!model.step(1, in: selected))
        #expect(model.url == u("c"))
    }

    @Test func steppingWhileClosedDoesNothing() {
        let model = PreviewModel()
        #expect(!model.step(1, in: selected))
        #expect(!model.isOpen)
    }

    @Test func aNewSelectionBringsItBackToWhereTheKeyboardIs() {
        let model = PreviewModel()
        model.show(u("c"))
        model.step(-1, in: selected)
        var s = Selection()
        s.click(u("z"))
        model.follow(s)
        #expect(model.url == u("z"))
    }
}
