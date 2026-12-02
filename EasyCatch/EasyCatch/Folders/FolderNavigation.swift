//
//  FolderNavigation.swift
//  EasyCatch
//
//  Where the user is inside each listed folder, as the views see it: one object shared by the panel (decision 54).
//  The rules live in `NavigationTrails`. Kept in memory only: it is forgotten when the app quits.
//

import Foundation
import Observation

@Observable
final class FolderNavigation {
    private(set) var trails = NavigationTrails()

    func trail(for id: Folder.ID) -> [URL] { trails.trail(for: id) }
    func depth(for id: Folder.ID) -> Int { trails.depth(for: id) }
    func location(for id: Folder.ID, root: URL) -> URL { trails.location(for: id, root: root) }

    // Every move is a switch with no animation (`Motion.instantly`).
    func enter(_ folder: URL, in id: Folder.ID, root: URL) {
        Motion.instantly { trails.enter(folder, in: id, root: root) }
    }
    func up(in id: Folder.ID) { Motion.instantly { trails.up(in: id) } }
    func go(toDepth depth: Int, in id: Folder.ID) { Motion.instantly { trails.go(toDepth: depth, in: id) } }
    func reset(_ id: Folder.ID) { Motion.instantly { trails.reset(id) } }
    func keepOnly(_ ids: Set<Folder.ID>) { trails.keepOnly(ids) }

    @discardableResult
    func show(_ target: URL, in id: Folder.ID, root: URL) -> Bool {
        var shown = false
        Motion.instantly { shown = trails.show(target, in: id, root: root) }
        return shown
    }

    /// Folders in a trail can be renamed, moved or deleted behind our back: every trail goes up to the nearest
    /// folder that is still there.
    func validate(_ ids: [Folder.ID], exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) {
        Motion.instantly { for id in ids { trails.validate(id, exists: exists) } }
    }
}
