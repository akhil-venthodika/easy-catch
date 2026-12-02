//
//  NavigationTrails.swift
//  EasyCatch
//
//  Where the user is inside each listed folder (PLAN decision 54): the folders opened one inside the other, outermost
//  first. An empty trail means the listed folder itself. Each listed folder keeps its own trail while the app runs;
//  nothing is saved to disk. Pure logic, so the rules are unit-tested.
//

import Foundation

nonisolated struct NavigationTrails: Equatable, Sendable {
    private(set) var trails: [UUID: [URL]] = [:]

    /// The folders opened inside this listed folder, outermost first.
    func trail(for id: UUID) -> [URL] { trails[id] ?? [] }

    /// 0 is the listed folder itself.
    func depth(for id: UUID) -> Int { trail(for: id).count }

    /// The folder the panel shows for this listed folder: the last one opened, or `root` itself.
    func location(for id: UUID, root: URL) -> URL { trail(for: id).last ?? root }

    /// Opens `folder`, which must sit directly inside where the panel is now. Returns whether it did.
    @discardableResult
    mutating func enter(_ folder: URL, in id: UUID, root: URL) -> Bool {
        let here = location(for: id, root: root)
        guard FolderPath.path(folder.deletingLastPathComponent()) == FolderPath.path(here) else { return false }
        trails[id, default: []].append(folder)
        return true
    }

    /// One level up. Nothing happens at the listed folder.
    mutating func up(in id: UUID) {
        guard var trail = trails[id], !trail.isEmpty else { return }
        trail.removeLast()
        trails[id] = trail.isEmpty ? nil : trail
    }

    /// Back to a level of the path: 0 is the listed folder, 1 the first folder opened, and so on. A level deeper
    /// than the trail changes nothing.
    mutating func go(toDepth depth: Int, in id: UUID) {
        guard let trail = trails[id], depth < trail.count else { return }
        trails[id] = depth <= 0 ? nil : Array(trail.prefix(depth))
    }

    /// Back to the listed folder itself.
    mutating func reset(_ id: UUID) { trails[id] = nil }

    /// Forgets the trails of listed folders that are no longer in the list.
    mutating func keepOnly(_ ids: Set<UUID>) {
        trails = trails.filter { ids.contains($0.key) }
    }

    /// Goes straight to a folder anywhere inside `root` (a row of the selection list). Returns false, and changes
    /// nothing, when `target` is not `root` or inside it.
    @discardableResult
    mutating func show(_ target: URL, in id: UUID, root: URL) -> Bool {
        guard let names = FolderPath.names(from: root, to: target) else { return false }
        var url = root
        var trail: [URL] = []
        for name in names {
            url = url.appendingPathComponent(name, isDirectory: true)
            trail.append(url)
        }
        trails[id] = trail.isEmpty ? nil : trail
        return true
    }

    /// A folder in the trail can be renamed, moved or deleted behind our back: go up to the nearest one that is
    /// still there.
    mutating func validate(_ id: UUID, exists: (URL) -> Bool) {
        guard var trail = trails[id] else { return }
        while let last = trail.last, !exists(last) { trail.removeLast() }
        trails[id] = trail.isEmpty ? nil : trail
    }
}
