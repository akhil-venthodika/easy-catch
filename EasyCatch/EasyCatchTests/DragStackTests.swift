//
//  DragStackTests.swift
//  EasyCatchTests
//
//  The gathering stack's rules (decision 47, Figma "Drag · Stack spec"): the agreed numbers, the file order, the badge,
//  the gathering over time and the dragged look. No views: the picture itself is checked by hand.
//

import AppKit
import CoreGraphics
import Foundation
import Testing

@testable import EasyCatch

private func u(_ name: String, in folder: String = "/Users/test/Downloads") -> URL {
    URL(fileURLWithPath: folder).appendingPathComponent(name)
}

private func close(_ a: Double, _ b: Double, tolerance: Double = 0.001) -> Bool { abs(a - b) <= tolerance }

struct DragStackShapeTests {
    @Test func theFanIsTheAgreedOne() {
        #expect(DragStack.maxPictures == 4)
        #expect(DragStack.angles == [0, -8, 7, -13])
        #expect(DragStack.gathered.map { [$0.width, $0.height] } == [[0, 0], [-5, -3], [6, -2], [-9, 3]])
        #expect(DragStack.scattered.map { [$0.width, $0.height] } == [[0, 0], [-52, -34], [50, -28], [-36, 42]])
    }

    @Test func theFrontPictureNeverMoves() {
        for spread in [0.0, 0.3, 1.0] {
            let front = DragStack.placement(at: 0, spread: spread)
            #expect(front.offset == .zero)
            #expect(front.angle == 0)
        }
    }

    @Test func gatheredIsTheFanAndScatteredHasNoTilt() {
        for i in 0..<DragStack.maxPictures {
            let gathered = DragStack.placement(at: i, spread: 0)
            #expect(gathered.offset == DragStack.gathered[i])
            #expect(gathered.angle == DragStack.angles[i])
            let scattered = DragStack.placement(at: i, spread: 1)
            #expect(scattered.offset == DragStack.scattered[i])
            #expect(scattered.angle == 0)
        }
    }

    @Test func halfwayIsHalfwayBetweenTheTwo() {
        let p = DragStack.placement(at: 1, spread: 0.5)
        #expect(close(p.offset.width, (-5 + -52) / 2))
        #expect(close(p.offset.height, (-3 + -34) / 2))
        #expect(close(p.angle, -4))
    }

    @Test func aSpreadOutsideZeroToOneIsHeldAtTheEnds() {
        #expect(DragStack.placement(at: 2, spread: -1) == DragStack.placement(at: 2, spread: 0))
        #expect(DragStack.placement(at: 2, spread: 7) == DragStack.placement(at: 2, spread: 1))
    }

    @Test func anIndexPastTheLastPictureSitsOnTheLastOne() {
        #expect(DragStack.placement(at: 9, spread: 0) == DragStack.placement(at: 3, spread: 0))
        #expect(DragStack.placement(at: -2, spread: 0) == DragStack.placement(at: 0, spread: 0))
    }
}

struct DragStackFilesTests {
    @Test func atMostFourPicturesAreDrawn() {
        #expect([0, 1, 2, 3, 4, 5, 7, 40].map(DragStack.pictureCount(forFiles:)) == [0, 1, 2, 3, 4, 4, 4, 4])
        let files = (1...7).map { u("f\($0).txt") }
        #expect(DragStack.pictureFiles(files) == Array(files.prefix(4)))
        #expect(DragStack.pictureFiles([u("a")]) == [u("a")])
    }

    /// One file shows just its picture; from two files on the badge appears, with the full count.
    @Test func theBadgeAppearsFromTwoFiles() {
        #expect(!DragStack.showsBadge(forFiles: 0))
        #expect(!DragStack.showsBadge(forFiles: 1))
        #expect(DragStack.showsBadge(forFiles: 2))
        #expect(DragStack.showsBadge(forFiles: 7))
    }

    @Test func theGrabbedFileComesFirstThenTheRestInSelectionOrder() {
        let a = u("a.txt")
        let b = u("b.txt", in: "/Users/test/Desktop")
        let c = u("c.txt")
        #expect(DragStack.files(grabbed: b, selection: [a, b, c]) == [b, a, c])
        #expect(DragStack.files(grabbed: a, selection: [a, b, c]) == [a, b, c])
    }

    /// Finder's rule: a file that isn't selected is dragged on its own.
    @Test func aFileThatIsNotSelectedGoesAlone() {
        let a = u("a.txt")
        let b = u("b.txt")
        let other = u("other.txt")
        #expect(DragStack.files(grabbed: other, selection: [a, b]) == [other])
        #expect(DragStack.files(grabbed: other, selection: []) == [other])
    }
}

struct DragStackPlacementTests {
    private let square = CGSize(width: 60, height: 60)

    @Test func aPictureKeepsItsShapeAndFitsTheTileSide() {
        #expect(DragStack.pictureSize(for: CGSize(width: 120, height: 60)) == CGSize(width: 60, height: 30))
        #expect(DragStack.pictureSize(for: CGSize(width: 30, height: 60)) == CGSize(width: 30, height: 60))
        #expect(DragStack.pictureSize(for: CGSize(width: 512, height: 512)) == square)
        #expect(DragStack.pictureSize(for: CGSize(width: 15, height: 30)) == CGSize(width: 30, height: 60))
    }

    @Test func aPictureWithNoSizeIsASquare() {
        #expect(DragStack.pictureSize(for: .zero) == square)
    }

    @Test func oneUntiltedPictureHasItsOwnSizePlusRoomForTheShadow() {
        let m = DragStack.shadowMargin
        let box = DragStack.bounds(of: [square], spread: 0)
        #expect(box == CGRect(x: -30 - m, y: -30 - m, width: 60 + 2 * m, height: 60 + 2 * m))
    }

    @Test func noPicturesHaveNoBounds() {
        #expect(DragStack.bounds(of: [], spread: 0) == .zero)
    }

    @Test func theBoundsHoldEveryPictureAtEverySpread() {
        let sizes = [square, CGSize(width: 46, height: 62), CGSize(width: 64, height: 48), square]
        for spread in [0.0, 0.25, 0.5, 1.0] {
            let box = DragStack.bounds(of: sizes, spread: spread)
            for (index, size) in sizes.enumerated() {
                let p = DragStack.placement(at: index, spread: spread)
                #expect(box.contains(CGPoint(x: p.offset.width, y: p.offset.height)))
                #expect(box.width >= size.width && box.height >= size.height)
            }
        }
    }

    @Test func theStackIsBiggerWhenScatteredThanWhenGathered() {
        let sizes = [square, square, square]
        let gathered = DragStack.bounds(of: sizes, spread: 0)
        let scattered = DragStack.bounds(of: sizes, spread: 1)
        #expect(scattered.width > gathered.width)
        #expect(scattered.height > gathered.height)
    }

    @Test func theGatheredFanIsWiderThanOnePicture() {
        let one = DragStack.bounds(of: [square], spread: 0)
        let fan = DragStack.bounds(of: [square, square], spread: 0)
        #expect(fan.width > one.width)
        #expect(fan.height > one.height)
    }

    @Test func theFrameCentresTheStackOnThePointerInAFlippedView() {
        let bounds = CGRect(x: -40, y: -20, width: 80, height: 70)
        let frame = DragStack.frame(forBounds: bounds, centre: CGPoint(x: 200, y: 300), flipped: true)
        #expect(frame == CGRect(x: 160, y: 280, width: 80, height: 70))
    }

    @Test func theFrameCentresTheStackOnThePointerInAnUnflippedView() {
        let bounds = CGRect(x: -40, y: -20, width: 80, height: 70)
        let frame = DragStack.frame(forBounds: bounds, centre: CGPoint(x: 200, y: 300), flipped: false)
        // y points up here: the stack's top is 20 above the centre, so the image's bottom is 50 below it.
        #expect(frame == CGRect(x: 160, y: 250, width: 80, height: 70))
    }

    @Test func theCentreIsWhereTheFrameWasPlaced() {
        let bounds = CGRect(x: -40, y: -20, width: 80, height: 70)
        for flipped in [true, false] {
            let centre = CGPoint(x: 123, y: 456)
            let frame = DragStack.frame(forBounds: bounds, centre: centre, flipped: flipped)
            #expect(DragStack.centre(ofFrame: frame, bounds: bounds, flipped: flipped) == centre)
        }
    }

    /// While it gathers the picture changes size; the stack must stay under the pointer.
    @Test func changingTheFrameKeepsTheCentre() {
        let scattered = DragStack.bounds(of: [square, square, square], spread: 1)
        let gathered = DragStack.bounds(of: [square, square, square], spread: 0)
        for flipped in [true, false] {
            let first = DragStack.frame(forBounds: scattered, centre: CGPoint(x: 80, y: 90), flipped: flipped)
            let centre = DragStack.centre(ofFrame: first, bounds: scattered, flipped: flipped)
            let next = DragStack.frame(forBounds: gathered, centre: centre, flipped: flipped)
            #expect(DragStack.centre(ofFrame: next, bounds: gathered, flipped: flipped) == CGPoint(x: 80, y: 90))
        }
    }
}

struct DragEndTests {
    /// Spike 8: a drop in Finder ended with `copy`; Esc ended with no operation.
    @Test func aDropIsAnyOperationAndACancelIsNone() {
        #expect(DragStep.ended(operation: []) == .ended(dropped: false))
        #expect(DragStep.ended(operation: .copy) == .ended(dropped: true))
        #expect(DragStep.ended(operation: .generic) == .ended(dropped: true))
        #expect(DragStep.ended(operation: .link) == .ended(dropped: true))
    }

    @Test func theDragStartsAfterAboutThreePoints() {
        #expect(DragStack.startDistance == 3)
    }
}

struct GatheringTests {
    @Test func itStartsScatteredAndEndsGathered() {
        #expect(Gathering.spread(at: 0, reduceMotion: false) == 1)
        #expect(Gathering.spread(at: Gathering.duration, reduceMotion: false) == 0)
        #expect(Gathering.spread(at: 5, reduceMotion: false) == 0)
        #expect(Gathering.spread(at: -1, reduceMotion: false) == 1)
    }

    /// The frames in the Figma spec (60 and 120 ms) were worked out from this curve.
    @Test func theCurveMatchesTheSpecSheet() {
        #expect(close(Gathering.spread(at: 0.060, reduceMotion: false), 0.439))
        #expect(close(Gathering.spread(at: 0.120, reduceMotion: false), 0.141))
        // Ease-out: most of the move is done by 100 ms.
        #expect(Gathering.spread(at: 0.100, reduceMotion: false) < 0.25)
    }

    @Test func itOnlyEverGathers() {
        let samples = stride(from: 0.0, through: Gathering.duration, by: 0.01).map {
            Gathering.spread(at: $0, reduceMotion: false)
        }
        #expect(samples == samples.sorted(by: >))
    }

    @Test func reduceMotionShowsTheStackGatheredFromTheStart() {
        #expect(Gathering.spread(at: 0, reduceMotion: true) == 0)
        #expect(Gathering.isFinished(at: 0, reduceMotion: true))
        #expect(Gathering.frameSpreads(reduceMotion: true) == [0])
    }

    @Test func itIsFinishedAfterTheDuration() {
        #expect(!Gathering.isFinished(at: 0, reduceMotion: false))
        #expect(!Gathering.isFinished(at: 0.249, reduceMotion: false))
        #expect(Gathering.isFinished(at: 0.25, reduceMotion: false))
    }

    @Test func theDrawnFramesRunFromScatteredToGathered() {
        let spreads = Gathering.frameSpreads(reduceMotion: false)
        #expect(spreads.count == Gathering.frameCount)
        #expect(spreads.first == 1)
        #expect(spreads.last == 0)
        #expect(spreads == spreads.sorted(by: >))
    }

    @Test func theFrameShownFollowsTheTimeThatHasPassed() {
        let n = Gathering.frameCount
        #expect(Gathering.frameIndex(at: 0, frameCount: n) == 0)
        #expect(Gathering.frameIndex(at: Gathering.duration, frameCount: n) == n - 1)
        #expect(Gathering.frameIndex(at: 3, frameCount: n) == n - 1)
        #expect(Gathering.frameIndex(at: -1, frameCount: n) == 0)
        #expect(Gathering.frameIndex(at: 0.125, frameCount: n) == 6)  // 5.5 rounds up
        #expect(Gathering.frameIndex(at: 0.1, frameCount: 1) == 0)
    }

    /// Spike 8: the first step came about 108 ms after the drag began. The picture must jump to where it should be by then,
    /// not start from the first frame and run late.
    @Test func aLateFirstStepDoesNotReplayTheStart() {
        #expect(Gathering.frameIndex(at: 0.108, frameCount: Gathering.frameCount) == 5)
    }
}

struct DraggedLookTests {
    @Test func aDraggedFileIsHalfOpaqueAndOthersAreNot() {
        #expect(DraggedLook.opacity(isBeingDragged: true) == 0.5)
        #expect(DraggedLook.opacity(isBeingDragged: false) == 1)
    }
}

@MainActor
struct DragStateTests {
    private let a = u("a.txt")
    private let b = u("b.txt", in: "/Users/test/Desktop")

    @Test func nothingIsDraggedAtFirst() {
        let state = DragState()
        #expect(!state.isDragging)
        #expect(!state.isBeingDragged(a))
    }

    @Test func aStartedDragMarksEveryFileItCarries() {
        let state = DragState()
        state.apply(.started([a, b]))
        #expect(state.isDragging)
        #expect(state.isBeingDragged(a))
        #expect(state.isBeingDragged(b))
        #expect(!state.isBeingDragged(u("c.txt")))
    }

    @Test func anEndedDragClearsThemWhetherOrNotItWasDropped() {
        for dropped in [true, false] {
            let state = DragState()
            state.apply(.started([a, b]))
            state.apply(.ended(dropped: dropped))
            #expect(!state.isDragging)
            #expect(!state.isBeingDragged(a))
        }
    }

    @Test func aNewDragReplacesTheLastOne() {
        let state = DragState()
        state.apply(.started([a]))
        state.apply(.started([b]))
        #expect(!state.isBeingDragged(a))
        #expect(state.isBeingDragged(b))
    }

    @Test func endingWithNothingDraggedIsHarmless() {
        let state = DragState()
        state.apply(.ended(dropped: false))
        #expect(!state.isDragging)
    }
}
