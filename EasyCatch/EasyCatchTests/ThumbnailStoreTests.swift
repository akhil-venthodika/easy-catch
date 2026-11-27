//
//  ThumbnailStoreTests.swift
//  EasyCatchTests
//
//  The Thumbnails layer: what is kept, what is asked again, what is never asked. A fake maker stands in for the system
//  generator; one test at the end uses the real generator on a real picture.
//

import AppKit
import CoreGraphics
import Foundation
import Testing
import UniformTypeIdentifiers

@testable import EasyCatch

/// A picture of the given size in points × pixels, made in memory.
nonisolated func makeImage(width: Int, height: Int) -> CGImage {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(CGColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()!
}

/// Counts how often it is asked, can be slow, and answers from a list (a missing entry means "no preview").
nonisolated final class FakeThumbnailMaker: ThumbnailMaking, @unchecked Sendable {
    private let lock = NSLock()
    private var answers: [String: CGImage] = [:]
    private var calls: [String] = []
    private var delay: Double = 0

    func answer(_ path: String, with image: CGImage) { lock.withLock { answers[path] = image } }
    func slowDown(by seconds: Double) { lock.withLock { delay = seconds } }
    var callCount: Int { lock.withLock { calls.count } }
    func calls(for path: String) -> Int { lock.withLock { calls.filter { $0 == path }.count } }

    func thumbnail(for url: URL, side: CGFloat, scale: CGFloat) async -> CGImage? {
        let (image, pause): (CGImage?, Double) = lock.withLock {
            calls.append(url.standardizedFileURL.path)
            return (answers[url.standardizedFileURL.path], delay)
        }
        if pause > 0 { try? await Task.sleep(for: .seconds(pause)) }
        return image
    }
}

@MainActor
struct ThumbnailStoreTests {
    let maker = FakeThumbnailMaker()
    let store: ThumbnailStore

    init() { store = ThumbnailStore(maker: maker) }

    private func item(_ path: String, modified: Date = Date(timeIntervalSince1970: 1_700_000_000), size: Int = 100)
        -> CatalogItem
    {
        CatalogItem(url: URL(fileURLWithPath: path), size: size, dateModified: modified)
    }

    @Test func theFirstRequestAsksTheMakerAndTheSecondComesFromMemory() async {
        maker.answer("/a/photo.png", with: makeImage(width: 64, height: 48))
        let photo = item("/a/photo.png")

        let first = await store.thumbnail(for: photo, side: 64, scale: 2)
        let second = await store.thumbnail(for: photo, side: 64, scale: 2)
        #expect(first != nil)
        #expect(second === first)
        #expect(maker.callCount == 1)
    }

    @Test func aFileWithNoPreviewIsRememberedAsHavingNone() async {
        let archive = item("/a/archive.zip")
        #expect(await store.thumbnail(for: archive, side: 64, scale: 2) == nil)
        #expect(await store.thumbnail(for: archive, side: 64, scale: 2) == nil)
        #expect(maker.callCount == 1, "scrolling past a zip must not ask the system again each time")

        let key = ThumbnailKey(item: archive, side: 64, scale: 2)
        guard let known = store.cached(key) else {
            Issue.record("the answer 'no preview' should be kept")
            return
        }
        #expect(known == nil)
    }

    @Test func aPreviewThatIsKeptCanBeReadAtOnce() async {
        maker.answer("/a/photo.png", with: makeImage(width: 64, height: 48))
        let photo = item("/a/photo.png")
        let key = ThumbnailKey(item: photo, side: 64, scale: 2)
        #expect(store.cached(key) == nil, "nothing is kept before the first request")

        _ = await store.thumbnail(for: photo, side: 64, scale: 2)
        guard let known = store.cached(key), let image = known else {
            Issue.record("the preview should be kept")
            return
        }
        #expect(image.width == 64)
    }

    @Test func tilesAskingTogetherForTheSameFileAskTheSystemOnce() async {
        maker.answer("/a/photo.png", with: makeImage(width: 64, height: 48))
        maker.slowDown(by: 0.2)
        let photo = item("/a/photo.png")

        async let one = store.thumbnail(for: photo, side: 64, scale: 2)
        async let two = store.thumbnail(for: photo, side: 64, scale: 2)
        async let three = store.thumbnail(for: photo, side: 64, scale: 2)
        let results = await [one, two, three]
        #expect(results.allSatisfy { $0 != nil })
        #expect(maker.callCount == 1)
    }

    @Test func editingAFileMakesANewPreview() async {
        maker.answer("/a/photo.png", with: makeImage(width: 64, height: 48))
        _ = await store.thumbnail(for: item("/a/photo.png"), side: 64, scale: 2)
        _ = await store.thumbnail(
            for: item("/a/photo.png", modified: Date(timeIntervalSince1970: 1_800_000_000)), side: 64, scale: 2)
        #expect(maker.calls(for: "/a/photo.png") == 2)
    }

    @Test func aChangeOfSizeAloneAlsoMakesANewPreview() async {
        maker.answer("/a/photo.png", with: makeImage(width: 64, height: 48))
        _ = await store.thumbnail(for: item("/a/photo.png", size: 100), side: 64, scale: 2)
        _ = await store.thumbnail(for: item("/a/photo.png", size: 250), side: 64, scale: 2)
        #expect(maker.callCount == 2)
    }

    @Test func aDifferentTileSizeOrScreenScaleIsADifferentPreview() async {
        maker.answer("/a/photo.png", with: makeImage(width: 64, height: 48))
        let photo = item("/a/photo.png")
        _ = await store.thumbnail(for: photo, side: 64, scale: 2)
        _ = await store.thumbnail(for: photo, side: 64, scale: 1)
        _ = await store.thumbnail(for: photo, side: 28, scale: 2)
        #expect(maker.callCount == 3)
    }

    @Test func foldersAreNeverAsked() async {
        let folder = CatalogItem(url: URL(fileURLWithPath: "/a/Sub"), isFolder: true)
        #expect(await store.thumbnail(for: folder, side: 64, scale: 2) == nil)
        #expect(maker.callCount == 0)
    }

    @Test func theSameFileWrittenTwoWaysIsOneKey() {
        let a = ThumbnailKey(item: item("/a/./photo.png"), side: 64, scale: 2)
        let b = ThumbnailKey(item: item("/a/photo.png"), side: 64, scale: 2)
        #expect(a == b)
        #expect(a.cacheKey == b.cacheKey)
    }

    @Test func differentFilesAreDifferentKeys() {
        let a = ThumbnailKey(item: item("/a/one.png"), side: 64, scale: 2)
        let b = ThumbnailKey(item: item("/a/two.png"), side: 64, scale: 2)
        #expect(a != b)
        #expect(a.cacheKey != b.cacheKey)
    }

    @Test func theCacheHasLimits() async {
        // Only the limits are checked: which entries NSCache drops, and when, is up to the system.
        let small = ThumbnailStore(maker: maker, countLimit: 3, memoryLimit: 1_000_000)
        for index in 0..<30 {
            maker.answer("/a/\(index).png", with: makeImage(width: 64, height: 48))
            _ = await small.thumbnail(for: item("/a/\(index).png"), side: 64, scale: 2)
        }
        let kept = (0..<30).filter {
            small.cached(ThumbnailKey(item: item("/a/\($0).png"), side: 64, scale: 2)) != nil
        }
        #expect(kept.count < 30, "with room for 3, not all 30 can still be kept")
    }
}

struct ListPhotoTests {
    private func shows(_ type: UTType?, folder: Bool = false) -> Bool {
        ItemFormatting.showsPhotoInList(
            CatalogItem(url: URL(fileURLWithPath: "/x"), contentType: type, isFolder: folder))
    }

    @Test func onlyImagesGetAPhotoInTheList() {
        #expect(shows(.png))
        #expect(shows(.jpeg))
        #expect(shows(.heic))
        #expect(shows(.svg))
        #expect(!shows(.pdf))
        #expect(!shows(.mp3))
        #expect(!shows(.zip))
        #expect(!shows(.plainText))
        #expect(!shows(nil))
        #expect(!shows(.folder, folder: true))
    }
}

/// The real system generator, on real files in the test's own folder inside the sandbox.
@MainActor
struct SystemThumbnailMakerTests {
    let temp: TempFolder

    init() throws { temp = try TempFolder() }

    private func writePNG(_ name: String, width: Int, height: Int) throws -> URL {
        let url = temp.url.appendingPathComponent(name)
        let rep = NSBitmapImageRep(cgImage: makeImage(width: width, height: height))
        try #require(rep.representation(using: .png, properties: [:])).write(to: url)
        return url
    }

    @Test func aPictureGetsARealPreviewThatKeepsItsShape() async throws {
        let url = try writePNG("wide.png", width: 600, height: 300)
        let image = try #require(await SystemThumbnailMaker().thumbnail(for: url, side: 64, scale: 2))
        #expect(image.width <= 128 && image.height <= 128)
        let ratio = Double(image.width) / Double(image.height)
        #expect(abs(ratio - 2.0) < 0.1, "a 2:1 picture should stay about 2:1, got \(ratio)")
    }

    @Test func aMissingFileHasNoPreview() async {
        let missing = temp.url.appendingPathComponent("gone.png")
        #expect(await SystemThumbnailMaker().thumbnail(for: missing, side: 64, scale: 2) == nil)
    }

    @Test func theStoreWorksWithTheRealMaker() async throws {
        let url = try writePNG("real.png", width: 400, height: 400)
        let item = CatalogItem(url: url, size: 1, dateModified: .now)
        let store = ThumbnailStore()
        #expect(await store.thumbnail(for: item, side: 64, scale: 2) != nil)
        #expect(await store.thumbnail(for: item, side: 64, scale: 2) != nil)
    }
}
