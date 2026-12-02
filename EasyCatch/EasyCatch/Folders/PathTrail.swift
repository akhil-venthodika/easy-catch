//
//  PathTrail.swift
//  EasyCatch
//
//  The path in the panel's header (decision 54, Figma "Subfolders"): the listed folder and the folders opened inside it.
//  There is room for about 170 pt, so the header tries the whole path first, then fewer parents, down to the current
//  folder alone. Whatever is left out becomes "…", a menu of the hidden levels. This file makes those variants; the
//  view picks the first that fits.
//

import Foundation

nonisolated struct PathSegment: Equatable, Identifiable, Sendable {
    /// 0 is the listed folder, 1 the first folder opened inside it, and so on.
    let depth: Int
    let name: String
    var id: Int { depth }
}

nonisolated struct PathVariant: Equatable, Sendable {
    /// Levels folded into "…": nearest to the current folder first, ending with the listed folder. Empty when the
    /// whole path is shown.
    let hidden: [PathSegment]
    /// What is shown, outermost first. The last one is the current folder.
    let shown: [PathSegment]
}

nonisolated enum PathTrail {
    /// The listed folder first, then each folder opened inside it. `displayName` is how a folder is worded for the
    /// user (Finder's name); the file name by default.
    static func segments(
        rootName: String, trail: [URL], displayName: (URL) -> String = { $0.lastPathComponent }
    ) -> [PathSegment] {
        let rest = trail.enumerated().map { PathSegment(depth: $0.offset + 1, name: displayName($0.element)) }
        return [PathSegment(depth: 0, name: rootName)] + rest
    }

    /// Every way to show the path, longest first: all levels, then all but the outermost, and so on down to the
    /// current folder alone.
    static func variants(_ segments: [PathSegment]) -> [PathVariant] {
        guard !segments.isEmpty else { return [] }
        return stride(from: segments.count, through: 1, by: -1).map { shown in
            PathVariant(
                hidden: Array(segments.prefix(segments.count - shown).reversed()),
                shown: Array(segments.suffix(shown)))
        }
    }
}
