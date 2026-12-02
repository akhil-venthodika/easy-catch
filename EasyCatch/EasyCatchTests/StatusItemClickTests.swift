//
//  StatusItemClickTests.swift
//  EasyCatchTests
//
//  Which clicks open the menu bar icon's right-click menu (PLAN decision 53, spike 9). Only the choice is tested here:
//  that a right-click on the icon reaches the app at all, and that the menu shows, is checked by hand.
//

import AppKit
import Testing

@testable import EasyCatch

@MainActor
struct StatusItemClickTests {
    // MARK: Which window

    @Test func theIconsWindowIsRecognised() {
        #expect(StatusItemClick.isStatusItemWindow(className: "NSStatusBarWindow"))
    }

    @Test(arguments: [
        "MenuBarExtraWindow<AnyView>", "AppKitWindow", "NSWindow", "NSOpenPanel", "NSPanel", "NSStatusItem", "",
    ])
    func otherWindowsAreNot(className: String) {
        #expect(!StatusItemClick.isStatusItemWindow(className: className))
    }

    // MARK: Which click

    @Test func aRightClickOpensTheMenu() {
        #expect(StatusItemClick.opensMenu(type: .rightMouseDown, modifiers: []))
    }

    @Test func aControlClickOpensTheMenu() {
        #expect(StatusItemClick.opensMenu(type: .leftMouseDown, modifiers: .control))
    }

    @Test func aPlainLeftClickDoesNotSoThePanelStillOpens() {
        #expect(!StatusItemClick.opensMenu(type: .leftMouseDown, modifiers: []))
    }

    @Test(arguments: [NSEvent.ModifierFlags.command, .shift, .option])
    func aLeftClickWithAnotherModifierDoesNotEither(modifier: NSEvent.ModifierFlags) {
        #expect(!StatusItemClick.opensMenu(type: .leftMouseDown, modifiers: modifier))
    }

    @Test(arguments: [
        NSEvent.ModifierFlags([.control, .command]), [.control, .option], [.control, .shift],
    ])
    func aControlClickWithAnotherModifierIsLeftAlone(modifiers: NSEvent.ModifierFlags) {
        #expect(!StatusItemClick.opensMenu(type: .leftMouseDown, modifiers: modifiers))
    }

    @Test(arguments: [NSEvent.EventType.rightMouseUp, .rightMouseDragged, .leftMouseUp, .leftMouseDragged, .mouseMoved])
    func onlyAMouseDownOpensTheMenu(type: NSEvent.EventType) {
        #expect(!StatusItemClick.opensMenu(type: type, modifiers: .control))
    }
}
