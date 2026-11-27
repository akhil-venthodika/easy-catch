//
//  DragTracker.swift
//  EasyCatch
//
//  The Drag layer's logic (ARCHITECTURE §2): turns the phases SwiftUI reports for a drag into two events, each sent once
//  per drag: "started" when the files are picked up and "ended" when the drag is over, saying whether they were dropped.
//  The drop sound hangs off the "ended" event (SOUND.md); picking files up is silent (decision 50).
//
//  Spikes 1 and 3: a real drop ends with an operation other than `cancel`; Esc and an app that refuses the files end
//  with `cancel`. "Data transfer completed" arrives at pick-up, also on cancelled drags, so it never means "dropped".
//

import AppKit
import Foundation

/// A drag phase, in the app's own words, so the rules can be tested without SwiftUI.
nonisolated enum DragStep: Equatable, Sendable {
    /// The drag began, carrying these files.
    case began([URL])
    /// The pointer is moving with the files.
    case moved
    /// The data was handed over. Arrives at pick-up, so it says nothing about a drop.
    case transferred
    /// The drag is over. `dropped` is false for a cancelled drag (Esc, or a target that refused the files).
    case ended(dropped: Bool)

    /// AppKit's `endedAt:operation:`: a drop ends with an operation (spike 8: `copy` in Finder), a cancelled drag
    /// (Esc, or a target that refuses the files) with none.
    static func ended(operation: NSDragOperation) -> DragStep { .ended(dropped: !operation.isEmpty) }
}

nonisolated enum DragEvent: Equatable, Sendable {
    case started([URL])
    case ended(dropped: Bool)
}

/// Remembers which drag it has seen, so each event goes out once even when a phase is reported more than once.
nonisolated struct DragTracker<SessionID: Hashable & Sendable>: Sendable {
    /// The drag that has started and not ended yet.
    private var active: SessionID?
    /// The last drag that ended, so a repeated "ended" for it is ignored.
    private var lastEnded: SessionID?

    mutating func update(_ session: SessionID, _ step: DragStep) -> DragEvent? {
        switch step {
        case .began(let files):
            guard active != session, lastEnded != session else { return nil }
            active = session
            return .started(files)
        case .moved, .transferred:
            return nil
        case .ended(let dropped):
            guard lastEnded != session else { return nil }
            lastEnded = session
            if active == session { active = nil }
            return .ended(dropped: dropped)
        }
    }
}
