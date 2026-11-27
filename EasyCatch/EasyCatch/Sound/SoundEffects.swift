//
//  SoundEffects.swift
//  EasyCatch
//
//  The Sound layer (ARCHITECTURE §2, SOUND.md): one short sound, for the moment you can't always see. Off unless
//  Settings → Sound is switched on. The rules live here and are unit-tested; the playing sits behind `SoundPlaying`.
//
//  Played with `AudioServicesPlaySystemSound` on a sound ID made from the system's own file, created once, never
//  with `NSSound` (decision 33, spike 4: macOS then also mutes it when "Play user interface sound effects" is off,
//  observed on macOS 26.7.3 and not documented by Apple). Easy Catch never reads that setting.
//

import AudioToolbox
import Foundation
import Observation
import os

private let log = Logger(subsystem: "com.akhilv.EasyCatch", category: "sound")

enum SoundEvent: CaseIterable {
    /// A drag ends in a drop. Not played for a cancelled drag (Esc, or an app that refuses the files).
    case drop

    /// The macOS system sound each event uses (SOUND.md §3, picked by ear in the running app).
    var systemSoundName: String {
        switch self {
        case .drop: "Glass"
        }
    }

    var fileURL: URL { URL(fileURLWithPath: "/System/Library/Sounds/\(systemSoundName).aiff") }

    /// The sound a drag event makes, if any: only a drag that ended in a drop. Picking files up is silent
    /// (Akhil, 2026-11-25, decision 50).
    static func event(for drag: DragEvent) -> SoundEvent? {
        switch drag {
        case .started: nil
        case .ended(let dropped): dropped ? .drop : nil
        }
    }
}

@MainActor
protocol SoundPlaying {
    func play(_ event: SoundEvent)
}

/// The system sounds, each made once on first use.
final class SystemSoundPlayer: SoundPlaying {
    private var ids: [SoundEvent: SystemSoundID] = [:]

    func play(_ event: SoundEvent) {
        guard let id = soundID(for: event) else { return }
        AudioServicesPlaySystemSound(id)
    }

    private func soundID(for event: SoundEvent) -> SystemSoundID? {
        if let id = ids[event] { return id }
        var id: SystemSoundID = 0
        let status = AudioServicesCreateSystemSoundID(event.fileURL as CFURL, &id)
        guard status == kAudioServicesNoError else {
            log.error("Can't load \(event.systemSoundName, privacy: .public): OSStatus \(status, privacy: .public)")
            return nil
        }
        ids[event] = id
        return id
    }
}

@MainActor @Observable
final class SoundEffects {
    @ObservationIgnored private let player: any SoundPlaying
    @ObservationIgnored private let isEnabled: () -> Bool

    /// - Parameter isEnabled: reads the in-app switch (Settings → Sound), off by default (decision 9).
    init(
        player: any SoundPlaying = SystemSoundPlayer(),
        isEnabled: @escaping () -> Bool = { UserDefaults.standard.bool(forKey: PrefKey.soundEffects) }
    ) {
        self.player = player
        self.isEnabled = isEnabled
    }

    /// Plays the sound, unless the in-app switch is off.
    func play(_ event: SoundEvent) {
        guard isEnabled() else { return }
        player.play(event)
    }

    /// The drag's events (`DragTracker` sends each once per drag): only the drop makes a sound.
    func handle(_ drag: DragEvent) {
        if let event = SoundEvent.event(for: drag) { play(event) }
    }
}
