//
//  PathTrailTests.swift
//  EasyCatchTests
//
//  The variants of the header's path (decision 54): the whole path, then fewer parents, down to the current folder.
//

import Foundation
import Testing

@testable import EasyCatch

private func seg(_ depth: Int, _ name: String) -> PathSegment { PathSegment(depth: depth, name: name) }

struct PathTrailTests {
    private let deep = [
        seg(0, "Downloads"), seg(1, "Client work"), seg(2, "Brand shoot"), seg(3, "Final selects"),
    ]

    @Test func theSegmentsAreTheListedFolderThenEachFolderOpened() {
        let trail = [
            URL(fileURLWithPath: "/Users/test/Downloads/Client work"),
            URL(fileURLWithPath: "/Users/test/Downloads/Client work/Brand shoot"),
        ]
        #expect(PathTrail.segments(rootName: "Downloads", trail: trail) == Array(deep.prefix(3)))
    }

    @Test func theListedFoldersLabelIsUsedAndFoldersAreNamedThroughTheCaller() {
        let trail = [URL(fileURLWithPath: "/Users/test/Downloads/Client work")]
        let segments = PathTrail.segments(
            rootName: "My downloads", trail: trail, displayName: { $0.lastPathComponent.uppercased() })
        #expect(segments == [seg(0, "My downloads"), seg(1, "CLIENT WORK")])
    }

    @Test func nothingOpenedIsJustTheListedFolder() {
        #expect(PathTrail.segments(rootName: "Downloads", trail: []) == [seg(0, "Downloads")])
    }

    @Test func theWholePathComesFirst() {
        let variants = PathTrail.variants(deep)
        #expect(variants.count == 4)
        #expect(variants[0] == PathVariant(hidden: [], shown: deep))
    }

    @Test func eachLaterVariantHidesOneMoreParentFromTheOutsideIn() {
        let variants = PathTrail.variants(deep)
        #expect(variants[1].shown == Array(deep.suffix(3)))
        #expect(variants[1].hidden == [seg(0, "Downloads")])
        #expect(variants[2].shown == Array(deep.suffix(2)))
        #expect(variants[2].hidden == [seg(1, "Client work"), seg(0, "Downloads")])
    }

    @Test func theLastVariantShowsOnlyTheCurrentFolderAndHidesTheRestNearestFirst() {
        let last = PathTrail.variants(deep)[3]
        #expect(last.shown == [seg(3, "Final selects")])
        #expect(last.hidden == [seg(2, "Brand shoot"), seg(1, "Client work"), seg(0, "Downloads")])
    }

    @Test func aSingleFolderHasOneVariantWithNothingHidden() {
        let variants = PathTrail.variants([seg(0, "Downloads")])
        #expect(variants == [PathVariant(hidden: [], shown: [seg(0, "Downloads")])])
    }

    @Test func noSegmentsGiveNoVariants() {
        #expect(PathTrail.variants([]).isEmpty)
    }
}
