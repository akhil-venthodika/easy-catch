//
//  AppearanceTests.swift
//  EasyCatchTests
//
//  The rules behind Settings → Appearance: the stored names, the four accents against DESIGN_LANGUAGE §3.2 (hex values
//  and its contrast table), and which macOS appearance each mode asks for. How the colors look in the panel, whether
//  system controls take the tint and whether System switches live are checked by hand (TESTING §2.6).
//

import AppKit
import Foundation
import Testing

@testable import EasyCatch

@MainActor
struct AppearanceTests {
    // MARK: Contrast (WCAG 2.x)

    private func luminance(_ c: RGB) -> Double {
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c.red) + 0.7152 * linear(c.green) + 0.0722 * linear(c.blue)
    }

    private func contrast(_ a: RGB, _ b: RGB) -> Double {
        let (hi, lo) = (max(luminance(a), luminance(b)), min(luminance(a), luminance(b)))
        return (hi + 0.05) / (lo + 0.05)
    }

    private let white = RGB(hex: 0xFFFFFF)
    /// The panel's stand-ins in DESIGN_LANGUAGE §3.2.
    private let panelLight = RGB(hex: 0xF2F2F4)
    private let panelDark = RGB(hex: 0x1E1E20)

    private var customAccents: [AccentChoice] { AccentChoice.allCases.filter { $0 != .system } }

    // MARK: The accents

    @Test func theStoredNamesAreStable() {
        // Saved in UserDefaults: renaming a case would reset everyone's choice.
        #expect(AccentChoice.allCases.map(\.rawValue) == ["system", "classicBlue", "moss", "vermilion", "plum"])
        #expect(AppearanceMode.allCases.map(\.rawValue) == ["system", "light", "dark"])
    }

    @Test func followSystemHasNoColourOfItsOwn() {
        #expect(AccentChoice.system.shades == nil)
        #expect(AccentChoice.system.tint == nil)
    }

    @Test func theFourAccentsHaveTheirAgreedColours() throws {
        let expected: [AccentChoice: (UInt32, UInt32)] = [
            .classicBlue: (0x0F4C81, 0x3474BA),
            .moss: (0x3D6B2C, 0x4A8034),
            .vermilion: (0xB5391B, 0xC8431F),
            .plum: (0x6E3A8C, 0x9852BC),
        ]
        for choice in customAccents {
            let shades = try #require(choice.shades)
            let want = try #require(expected[choice])
            #expect(shades.light == RGB(hex: want.0), "\(choice) light")
            #expect(shades.dark == RGB(hex: want.1), "\(choice) dark")
        }
    }

    @Test func whiteIsReadableOnEveryAccent() throws {
        for choice in customAccents {
            let shades = try #require(choice.shades)
            #expect(contrast(white, shades.light) >= 4.5, "\(choice) light")
            #expect(contrast(white, shades.dark) >= 4.5, "\(choice) dark")
        }
    }

    @Test func everyAccentStandsOutFromThePanel() throws {
        for choice in customAccents {
            let shades = try #require(choice.shades)
            #expect(contrast(shades.light, panelLight) >= 3, "\(choice) light")
            #expect(contrast(shades.dark, panelDark) >= 3, "\(choice) dark")
        }
    }

    @Test func theWorstCasesMatchTheDesignDoc() throws {
        // DESIGN_LANGUAGE §3.2: 4.74 (Moss, dark) and 3.38 (Plum, dark).
        let moss = try #require(AccentChoice.moss.shades)
        let plum = try #require(AccentChoice.plum.shades)
        #expect(abs(contrast(white, moss.dark) - 4.74) < 0.01)
        #expect(abs(contrast(plum.dark, panelDark) - 3.38) < 0.01)
    }

    // MARK: The mode

    @Test func systemHandsTheChoiceBackToMacOS() {
        #expect(AppearanceMode.system.appearance == nil)
    }

    @Test func lightAndDarkAskForTheirOwnAppearance() {
        #expect(AppearanceMode.light.appearance?.name == .aqua)
        #expect(AppearanceMode.dark.appearance?.name == .darkAqua)
    }
}
