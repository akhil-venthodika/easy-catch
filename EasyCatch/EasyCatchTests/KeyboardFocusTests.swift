//
//  KeyboardFocusTests.swift
//  EasyCatchTests
//
//  Where the keyboard focus ring goes in the file area (Phase 4 accessibility finding, 2026-11-26: nothing showed where
//  focus was). The ring is for keyboard use only, as on the web's :focus-visible: a mouse click never shows it.
//

import Foundation
import Testing

@testable import EasyCatch

private func file(_ name: String) -> URL { URL(fileURLWithPath: "/Users/test/Downloads/\(name)") }

struct KeyboardFocusTargetTests {
    private let visible = [file("a"), file("b"), file("c")]

    @Test func noRingWhenTheKeyboardIsNotInUse() {
        #expect(KeyboardFocus.target(focus: file("b"), visible: visible, isShown: false) == nil)
        #expect(KeyboardFocus.target(focus: nil, visible: visible, isShown: false) == nil)
    }

    @Test func theRingIsOnTheFileTheArrowKeysMoveFrom() {
        #expect(KeyboardFocus.target(focus: file("b"), visible: visible, isShown: true) == file("b"))
    }

    @Test func withNothingFocusedTheRingIsOnTheFirstFile() {
        #expect(KeyboardFocus.target(focus: nil, visible: visible, isShown: true) == file("a"))
    }

    @Test func aFocusedFileInAnotherFolderGivesTheFirstFileHere() {
        // Selection carries across folders; the arrow keys start from the first file when the cursor isn't on screen.
        #expect(KeyboardFocus.target(focus: file("elsewhere"), visible: visible, isShown: true) == file("a"))
    }

    @Test func noFilesMeansNoRing() {
        #expect(KeyboardFocus.target(focus: nil, visible: [], isShown: true) == nil)
        #expect(KeyboardFocus.target(focus: file("a"), visible: [], isShown: true) == nil)
    }
}

@MainActor
struct InputModalityTests {
    @Test func startsAsMouseSoNothingShowsWhenThePanelOpens() {
        #expect(!InputModality().isKeyboard)
    }

    @Test func aKeyPressMakesItKeyboard() {
        let modality = InputModality()
        modality.keyPressed()
        #expect(modality.isKeyboard)
    }

    @Test func aMouseClickMakesItMouseAgain() {
        let modality = InputModality()
        modality.keyPressed()
        modality.mouseClicked()
        #expect(!modality.isKeyboard)
    }

    @Test func escapeHidesTheRing() {
        let modality = InputModality()
        modality.keyPressed()
        modality.escapePressed()
        #expect(!modality.isKeyboard)
    }

    @Test func anotherKeyAfterEscapeBringsTheRingBack() {
        let modality = InputModality()
        modality.keyPressed()
        modality.escapePressed()
        modality.keyPressed()
        #expect(modality.isKeyboard)
    }

    @Test func onlyTheEscapeKeyCountsAsEscape() {
        #expect(InputModality.isEscape("\u{1B}"))
        #expect(!InputModality.isEscape("e"))
        #expect(!InputModality.isEscape("\t"))
        #expect(!InputModality.isEscape(" "))
        #expect(!InputModality.isEscape(nil))
    }

}
