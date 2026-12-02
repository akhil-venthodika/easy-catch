//
//  WatchedFolders.swift
//  EasyCatch
//
//  Which folders the Catalog lists and watches (decision 54): the listed folders, the folder the panel shows now, and
//  the folder of every selected file, so a selected file that is deleted leaves the selection even when you are
//  looking somewhere else. Folders that are none of these are not watched. Pure logic, so it is unit-tested.
//

import Foundation

nonisolated enum WatchedFolders {
    /// Each folder once (by path), in this order: the listed folders, the one shown, then the folders of the
    /// selected files.
    static func make(listed: [URL], showing: URL?, selected: [URL]) -> [URL] {
        var seen: Set<String> = []
        var folders: [URL] = []
        for url in listed + (showing.map { [$0] } ?? []) + selected.map({ $0.deletingLastPathComponent() }) {
            if seen.insert(FolderPath.path(url)).inserted { folders.append(url) }
        }
        return folders
    }
}
