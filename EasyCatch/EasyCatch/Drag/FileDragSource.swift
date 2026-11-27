//
//  FileDragSource.swift
//  EasyCatch
//
//  The drag (decision 47). Started in AppKit, with one dragging item per file, so the drag image can be the gathering
//  stack and still show files that aren't on screen (spike 8, route C). Files go as file URLs (decision 26); a drop in
//  another app is always a copy. It reports "started" and "ended" through `DragTracker`, and while the drag lifts off it
//  swaps the drag image for each step of the gathering, picked by the time that has passed (`Gathering`).
//
//  Only the first item carries a picture; the others have a 1 pt frame and no image. macOS counts the items for the badge.
//  Where it can't be unit-tested (the drag session itself) it is checked by hand.
//

import AppKit
import SwiftUI
import os

private let log = Logger(subsystem: "com.akhilv.EasyCatch", category: "drag")

@MainActor
final class FileDragSource: NSObject, NSDraggingSource {
    static let shared = FileDragSource()

    private var tracker = DragTracker<Int>()
    private var session: NSDraggingSession?
    private weak var view: NSView?
    private var files: [URL] = []
    private var frames: [DragStackFrame] = []
    private var shown = 0
    private var startedAt = Date.now
    private var timer: Timer?
    private var onEvent: ((DragEvent) -> Void)?

    /// A drag is running. The gesture that starts drags keeps calling until the button is up, so this stops a second one.
    var isActive: Bool { session != nil }

    /// Starts a drag of `files` (the grabbed one first) from `view`, using the mouse event that moved far enough.
    func begin(
        files: [URL], pictures: [DragPicture], view: NSView, event: NSEvent, reduceMotion: Bool, scale: CGFloat,
        colorScheme: ColorScheme, onEvent: @escaping (DragEvent) -> Void
    ) {
        guard session == nil, !files.isEmpty else { return }
        self.files = files
        self.view = view
        self.onEvent = onEvent
        frames = DragStackRenderer.frames(
            for: pictures, reduceMotion: reduceMotion, scale: scale, colorScheme: colorScheme)
        shown = 0

        let pointer = view.convert(event.locationInWindow, from: nil)
        let items = files.enumerated().map { index, file -> NSDraggingItem in
            let item = NSDraggingItem(pasteboardWriter: file as NSURL)
            if index == 0, let first = frames.first {
                item.setDraggingFrame(
                    DragStack.frame(forBounds: first.bounds, centre: pointer, flipped: view.isFlipped),
                    contents: first.image)
            } else {
                item.setDraggingFrame(NSRect(x: pointer.x, y: pointer.y, width: 1, height: 1), contents: nil)
            }
            return item
        }

        let session = view.beginDraggingSession(with: items, event: event, source: self)
        session.draggingFormation = .none
        session.draggingLeaderIndex = 0
        // A cancelled drag (Esc, or a target that refuses the files): the picture flies back to where the drag began.
        session.animatesToStartingPositionsOnCancelOrFail = true
        self.session = session
        startedAt = .now
        log.debug("Drag begun, \(files.count) file(s), \(self.frames.count) frame(s)")
        if frames.count > 1 { startGathering() }
    }

    // MARK: Gathering

    private func startGathering() {
        timer?.invalidate()
        // A drag runs the main run loop in its tracking mode, so the timer has to be in the common modes to keep firing.
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        let elapsed = Date.now.timeIntervalSince(startedAt)
        let index = Gathering.frameIndex(at: elapsed, frameCount: frames.count)
        if index != shown { show(index) }
        if Gathering.isFinished(at: elapsed, reduceMotion: false) { stopGathering() }
    }

    /// Swaps the drag image for another step. The picture changes size as it gathers, so the frame is set again with the
    /// stack's centre kept where it is now (under the pointer).
    private func show(_ index: Int) {
        guard let session, let view, frames.indices.contains(index), frames.indices.contains(shown) else { return }
        let from = frames[shown].bounds
        let next = frames[index]
        let flipped = view.isFlipped
        session.enumerateDraggingItems(options: [], for: view, classes: [NSURL.self], searchOptions: [:]) {
            item, position, stop in
            guard position == 0 else { return }
            let centre = DragStack.centre(ofFrame: item.draggingFrame, bounds: from, flipped: flipped)
            item.setDraggingFrame(
                DragStack.frame(forBounds: next.bounds, centre: centre, flipped: flipped), contents: next.image)
            stop.pointee = true
        }
        shown = index
    }

    private func stopGathering() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: NSDraggingSource

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext)
        -> NSDragOperation
    {
        // Another app always gets a copy; the originals stay (INTERACTION §5).
        .copy
    }

    func draggingSession(_ session: NSDraggingSession, willBeginAt screenPoint: NSPoint) {
        emit(.began(files), for: session)
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        stopGathering()
        emit(.ended(operation: operation), for: session)
        log.debug("Drag ended, operation \(operation.rawValue)")
        self.session = nil
        frames = []
        files = []
        onEvent = nil
    }

    private func emit(_ step: DragStep, for session: NSDraggingSession) {
        if let event = tracker.update(session.draggingSequenceNumber, step) { onEvent?(event) }
    }
}
