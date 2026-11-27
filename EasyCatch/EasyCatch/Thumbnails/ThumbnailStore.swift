//
//  ThumbnailStore.swift
//  EasyCatch
//
//  The Thumbnails layer (ARCHITECTURE §2): real previews of files, asked of the system's thumbnail generator and kept in
//  memory. Keyed by file, modified date, size and pixel size, so editing a file gives it a fresh preview.
//  Memory only (ARCHITECTURE §3): rebuilt on launch.
//

import CoreGraphics
import Foundation
import Observation
import QuickLookThumbnailing

/// Makes one preview. A protocol, so the store can be tested without the system generator.
nonisolated protocol ThumbnailMaking: Sendable {
    /// A preview that fits in `side` × `side` points at `scale`, or `nil` when the file has no preview.
    func thumbnail(for url: URL, side: CGFloat, scale: CGFloat) async -> CGImage?
}

/// The system's thumbnail generator (the one Finder uses). Only real previews are accepted: where a file has none
/// (an archive, a disk image) the caller keeps the file's icon.
nonisolated struct SystemThumbnailMaker: ThumbnailMaking {
    func thumbnail(for url: URL, side: CGFloat, scale: CGFloat) async -> CGImage? {
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: side, height: side), scale: scale, representationTypes: .thumbnail)
        do {
            return try await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).cgImage
        } catch {
            return nil
        }
    }
}

/// What identifies one preview. A change to the file's modified date or size means a different key.
nonisolated struct ThumbnailKey: Hashable, Sendable {
    let path: String
    let modified: Date
    let size: Int?
    /// Pixels, not points: the same file at another screen scale or tile size is a different preview.
    let pixels: Int

    init(item: CatalogItem, side: CGFloat, scale: CGFloat) {
        path = item.url.standardizedFileURL.path
        modified = item.dateModified
        size = item.size
        pixels = Int((side * scale).rounded())
    }

    var cacheKey: NSString {
        "\(path)|\(modified.timeIntervalSinceReferenceDate)|\(size ?? -1)|\(pixels)" as NSString
    }
}

@Observable
final class ThumbnailStore {
    /// An entry can be `nil`: "asked, and there is no preview", so the system isn't asked again for every scroll.
    private final class Entry {
        let image: CGImage?
        init(_ image: CGImage?) { self.image = image }
    }

    @ObservationIgnored private let maker: any ThumbnailMaking
    @ObservationIgnored private let cache = NSCache<NSString, Entry>()
    @ObservationIgnored private var inFlight: [ThumbnailKey: Task<CGImage?, Never>] = [:]

    /// - Parameters:
    ///   - countLimit: most previews kept. The oldest go first; they are simply made again when needed.
    ///   - memoryLimit: most bytes of preview pictures kept.
    init(
        maker: any ThumbnailMaking = SystemThumbnailMaker(), countLimit: Int = 1500, memoryLimit: Int = 96 * 1024 * 1024
    ) {
        self.maker = maker
        cache.countLimit = countLimit
        cache.totalCostLimit = memoryLimit
    }

    /// The preview if it is already kept, right now. `.some(nil)` means "known to have none".
    func cached(_ key: ThumbnailKey) -> CGImage?? {
        cache.object(forKey: key.cacheKey).map { $0.image }
    }

    /// The preview for a file, from memory or from the system. `nil` when the file has no preview.
    /// Folders are never asked: they have no preview, only an icon.
    func thumbnail(for item: CatalogItem, side: CGFloat, scale: CGFloat) async -> CGImage? {
        guard !item.isFolder else { return nil }
        let key = ThumbnailKey(item: item, side: side, scale: scale)
        if let known = cached(key) { return known }
        if let running = inFlight[key] { return await running.value }

        let maker = maker
        let url = item.url
        let task = Task { await maker.thumbnail(for: url, side: side, scale: scale) }
        inFlight[key] = task
        let image = await task.value
        inFlight[key] = nil
        let cost = image.map { $0.bytesPerRow * $0.height } ?? 0
        cache.setObject(Entry(image), forKey: key.cacheKey, cost: cost)
        return image
    }
}
