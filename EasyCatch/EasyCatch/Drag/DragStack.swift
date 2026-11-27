//
//  DragStack.swift
//  EasyCatch
//
//  The numbers and rules behind the gathering stack (decision 47, Figma "Drag · Stack spec"): which files are drawn and in
//  what order, where each picture sits in the fan, how the gathering moves over time, and how a dragged file looks in
//  the panel. No views and no AppKit, so it can be unit-tested. The drag source (`FileDragSource`) draws from these.
//

import CoreGraphics
import Foundation

/// The stack's shape. Angles are clockwise-positive and offsets are in points with y pointing down, like SwiftUI.
nonisolated enum DragStack {
    /// Most pictures drawn. Dragging more files only changes the count badge.
    static let maxPictures = 4

    /// Tilt of each picture in the gathered fan, front picture first.
    static let angles: [Double] = [0, -8, 7, -13]
    /// Where each picture sits from the centre once gathered.
    static let gathered: [CGSize] = [
        CGSize(width: 0, height: 0), CGSize(width: -5, height: -3), CGSize(width: 6, height: -2),
        CGSize(width: -9, height: 3),
    ]
    /// Where each picture starts when the drag lifts off, before it gathers (no tilt).
    static let scattered: [CGSize] = [
        CGSize(width: 0, height: 0), CGSize(width: -52, height: -34), CGSize(width: 50, height: -28),
        CGSize(width: -36, height: 42),
    ]

    /// Where one picture sits. `spread` is 0 when gathered and 1 when scattered. An index past the last picture sits on
    /// the last one.
    static func placement(at index: Int, spread: Double) -> Placement {
        let i = min(max(index, 0), maxPictures - 1)
        let t = CGFloat(min(max(spread, 0), 1))
        let from = gathered[i]
        let to = scattered[i]
        return Placement(
            offset: CGSize(
                width: from.width + (to.width - from.width) * t, height: from.height + (to.height - from.height) * t),
            angle: angles[i] * Double(1 - t))
    }

    struct Placement: Equatable, Sendable {
        var offset: CGSize
        var angle: Double
    }

    /// How many pictures are drawn for this many files.
    static func pictureCount(forFiles count: Int) -> Int { min(max(count, 0), maxPictures) }

    /// The badge says how many files go, so it only appears when it is more than one. It shows the full count.
    static func showsBadge(forFiles count: Int) -> Bool { count > 1 }

    /// The files in the order they are carried: the one grabbed first (it is in front), then the rest of the selection in
    /// selection order. A file that isn't selected goes alone (Finder's rule, INTERACTION §5).
    static func files(grabbed: URL, selection: [URL]) -> [URL] {
        selection.contains(grabbed) ? [grabbed] + selection.filter { $0 != grabbed } : [grabbed]
    }

    /// The files that get a picture.
    static func pictureFiles(_ files: [URL]) -> [URL] { Array(files.prefix(maxPictures)) }

    // MARK: Size and position

    /// The longest side of a picture: the same as a tile's picture (`TileMetrics.picture`).
    static let pictureSide: CGFloat = 60
    /// Room kept round the pictures for their soft shadow (radius 1, one point down), so it isn't cut off.
    static let shadowMargin: CGFloat = 3
    /// How far the pointer moves before a drag starts (INTERACTION §5).
    static let startDistance: CGFloat = 3

    /// A picture keeps its own shape, scaled so its longest side is `pictureSide`.
    static func pictureSize(for natural: CGSize) -> CGSize {
        let longest = max(natural.width, natural.height)
        guard longest > 0 else { return CGSize(width: pictureSide, height: pictureSide) }
        let scale = pictureSide / longest
        return CGSize(width: natural.width * scale, height: natural.height * scale)
    }

    /// The smallest rectangle round the pictures at this spread, with room for the shadow. Coordinates are from the stack's
    /// centre (the pointer), y pointing down. Pictures are turned about their own centres.
    static func bounds(of sizes: [CGSize], spread: Double) -> CGRect {
        var box: CGRect?
        for (index, size) in sizes.prefix(maxPictures).enumerated() {
            let placement = placement(at: index, spread: spread)
            let radians = placement.angle * .pi / 180
            let cosine = CGFloat(cos(radians))
            let sine = CGFloat(sin(radians))
            for (dx, dy) in [(-1, -1), (1, -1), (1, 1), (-1, 1)] as [(CGFloat, CGFloat)] {
                let x = dx * size.width / 2
                let y = dy * size.height / 2
                let corner = CGRect(
                    x: placement.offset.width + x * cosine - y * sine,
                    y: placement.offset.height + x * sine + y * cosine, width: 0, height: 0)
                box = box.map { $0.union(corner) } ?? corner
            }
        }
        guard let box else { return .zero }
        return box.insetBy(dx: -shadowMargin, dy: -shadowMargin)
    }

    /// Where the drag image goes so the stack's centre sits on `centre`. `bounds` is from `bounds(of:spread:)`. AppKit's
    /// views are either flipped (y down) or not (y up), and the SwiftUI window is flipped: the frame depends on which.
    static func frame(forBounds bounds: CGRect, centre: CGPoint, flipped: Bool) -> CGRect {
        let fromLeft = -bounds.minX
        let fromTop = -bounds.minY
        let y = flipped ? centre.y - fromTop : centre.y + fromTop - bounds.height
        return CGRect(x: centre.x - fromLeft, y: y, width: bounds.width, height: bounds.height)
    }

    /// The opposite of `frame(forBounds:centre:flipped:)`: where the stack's centre is, given where its image is now.
    static func centre(ofFrame frame: CGRect, bounds: CGRect, flipped: Bool) -> CGPoint {
        let fromLeft = -bounds.minX
        let fromTop = -bounds.minY
        return CGPoint(x: frame.minX + fromLeft, y: flipped ? frame.minY + fromTop : frame.maxY - fromTop)
    }
}

/// The gathering: the pictures start scattered round the pointer and settle into the fan over 250 ms, ease-out
/// (`motion.standard`). Its position is worked out from the time that has passed, not from a count of steps: in spike 8
/// the first step came about 108 ms after the drag began, and a fixed number of steps would have run late.
nonisolated enum Gathering {
    static let duration: TimeInterval = 0.25
    /// Pictures of the stack drawn ahead of time, from scattered to gathered.
    static let frameCount = 12

    /// 1 while scattered, 0 once gathered. Ease-out cubic: most of the move happens early. Reduce Motion shows the
    /// stack gathered from the start.
    static func spread(at elapsed: TimeInterval, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        let progress = min(max(elapsed / duration, 0), 1)
        return pow(1 - progress, 3)
    }

    static func isFinished(at elapsed: TimeInterval, reduceMotion: Bool) -> Bool {
        reduceMotion || elapsed >= duration
    }

    /// The spread of each picture drawn ahead of time, evenly spaced in time. One gathered picture under Reduce Motion.
    static func frameSpreads(reduceMotion: Bool) -> [Double] {
        guard !reduceMotion else { return [0] }
        return (0..<frameCount).map { step in
            spread(at: duration * Double(step) / Double(frameCount - 1), reduceMotion: false)
        }
    }

    /// Which drawn picture to show after `elapsed` seconds: the nearest one in time, never past the last.
    static func frameIndex(at elapsed: TimeInterval, frameCount: Int) -> Int {
        guard frameCount > 1 else { return 0 }
        let progress = min(max(elapsed / duration, 0), 1)
        return Int((progress * Double(frameCount - 1)).rounded())
    }
}

/// How a dragged file looks in the panel while the drag lasts (decision 47): the tile or row at half opacity, with its
/// selection mark and name pill kept.
nonisolated enum DraggedLook {
    static let opacity = 0.5
    static func opacity(isBeingDragged: Bool) -> Double { isBeingDragged ? opacity : 1 }
}
