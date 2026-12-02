//
//  FolderPath.swift
//  EasyCatch
//
//  Where a file or folder sits inside another one (decision 54): pure string work on standardized paths, so it is
//  tested without a disk. Paths are compared exactly, as the rest of the app does (no case folding, no symlinks).
//

import Foundation

nonisolated enum FolderPath {
    /// The standardized path, without a trailing slash.
    static func path(_ url: URL) -> String { url.standardizedFileURL.path }

    /// Is `url` somewhere inside `folder`, at any depth? A folder is not inside itself, and "Downloads2" is not
    /// inside "Downloads".
    static func isInside(_ url: URL, _ folder: URL) -> Bool {
        let inner = path(url)
        let outer = path(folder)
        guard inner != outer else { return false }
        return outer == "/" ? inner.hasPrefix("/") : inner.hasPrefix(outer + "/")
    }

    /// The folder names to walk from `root` down to `target`: `[]` when they are the same folder, `nil` when
    /// `target` is not `root` or inside it.
    static func names(from root: URL, to target: URL) -> [String]? {
        let outer = path(root)
        let inner = path(target)
        if inner == outer { return [] }
        guard isInside(target, root) else { return nil }
        let rest = outer == "/" ? String(inner.dropFirst()) : String(inner.dropFirst(outer.count + 1))
        return rest.split(separator: "/").map(String.init)
    }
}
