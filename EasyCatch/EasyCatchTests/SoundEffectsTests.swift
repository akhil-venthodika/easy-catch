//
//  SoundEffectsTests.swift
//  EasyCatchTests
//
//  The sound rules (SOUND.md, decisions 9, 24, 31, 33): which event makes which sound, and that nothing plays while
//  the in-app switch is off. A fake player stands in for the speakers, so what you actually hear, how loud it is and
//  whether macOS mutes it with "Play user interface sound effects" off are checked by hand (TESTING §2.5).
//

import Foundation
import Testing

@testable import EasyCatch

@MainActor
final class FakeSoundPlayer: SoundPlaying {
    private(set) var played: [SoundEvent] = []
    func play(_ event: SoundEvent) { played.append(event) }
}

@MainActor
struct SoundEffectsTests {
    let player = FakeSoundPlayer()

    private func effects(on: Bool = true) -> SoundEffects {
        SoundEffects(player: player, isEnabled: { on })
    }

    private let files = [URL(fileURLWithPath: "/Users/test/Downloads/a.txt")]

    // MARK: Which drag event makes which sound

    @Test func aDragStartingMakesNoSound() {
        #expect(SoundEvent.event(for: .started(files)) == nil)
    }

    @Test func aDropMakesTheDropSound() {
        #expect(SoundEvent.event(for: .ended(dropped: true)) == .drop)
    }

    @Test func aCancelledDragMakesNoSound() {
        #expect(SoundEvent.event(for: .ended(dropped: false)) == nil)
    }

    @Test func aWholeDragPlaysOnlyTheDropSound() {
        let effects = effects()
        effects.handle(.started(files))
        effects.handle(.ended(dropped: true))
        #expect(player.played == [.drop])
    }

    @Test func aCancelledDragIsSilentFromStartToEnd() {
        let effects = effects()
        effects.handle(.started(files))
        effects.handle(.ended(dropped: false))
        #expect(player.played.isEmpty)
    }

    // MARK: The switch

    @Test func nothingPlaysWhileTheSwitchIsOff() {
        let effects = effects(on: false)
        effects.handle(.started(files))
        effects.handle(.ended(dropped: true))
        effects.play(.drop)
        #expect(player.played.isEmpty)
    }

    @Test func theSwitchIsReadEachTime() {
        var on = false
        let effects = SoundEffects(player: player, isEnabled: { on })
        effects.play(.drop)
        on = true
        effects.play(.drop)
        on = false
        effects.play(.drop)
        #expect(player.played == [.drop])
    }

    // MARK: Which system sound

    @Test func theDropHasItsAgreedSystemSound() {
        #expect(SoundEvent.drop.systemSoundName == "Glass")
    }

    @Test func soundsAreTheSystemsOwnFiles() {
        #expect(SoundEvent.drop.fileURL.path == "/System/Library/Sounds/Glass.aiff")
    }

    @Test func theSystemSoundFilesExistOnThisMac() {
        // A macOS update could rename or remove them: this fails loudly instead of the app going quiet.
        for event in SoundEvent.allCases {
            #expect(FileManager.default.fileExists(atPath: event.fileURL.path), "\(event.systemSoundName)")
        }
    }
}
