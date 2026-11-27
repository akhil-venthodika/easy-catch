//
//  DragPictures.swift
//  EasyCatch
//
//  Finds the pictures for the stack. The files in view already have their previews in the `ThumbnailStore`; files in
//  other folders aren't on screen, so their previews are asked for as soon as they are among the first few selected
//  (`prefetch`). A drag can't wait for a preview, so a file without one yet shows its macOS icon, as its tile does.
//

import AppKit

@MainActor
enum DragPictures {
    /// The pictures for the files that get one, now, in order.
    static func pictures(for files: [URL], catalog: Catalog, store: ThumbnailStore, scale: CGFloat) -> [DragPicture] {
        DragStack.pictureFiles(files).map { file in
            if let item = item(for: file, in: catalog),
                let cached = store.cached(ThumbnailKey(item: item, side: TileMetrics.picture, scale: scale)),
                let preview = cached
            {
                let size = NSSize(width: CGFloat(preview.width) / scale, height: CGFloat(preview.height) / scale)
                return DragPicture(image: NSImage(cgImage: preview, size: size), isPreview: true)
            }
            return DragPicture(image: NSWorkspace.shared.icon(forFile: file.path), isPreview: false)
        }
    }

    /// Asks for the previews of the files that could be drawn, so they are ready when a drag starts. The first four selected
    /// files cover every case: the grabbed file is on screen (so already kept) and the other three come from the front of
    /// the selection.
    static func prefetch(_ files: [URL], catalog: Catalog, store: ThumbnailStore, scale: CGFloat) async {
        for file in DragStack.pictureFiles(files) {
            guard let item = item(for: file, in: catalog) else { continue }
            _ = await store.thumbnail(for: item, side: TileMetrics.picture, scale: scale)
        }
    }

    private static func item(for file: URL, in catalog: Catalog) -> CatalogItem? {
        catalog.items(in: file.deletingLastPathComponent()).first { $0.url == file }
    }
}
