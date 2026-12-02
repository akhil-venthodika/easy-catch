//
//  SelectionPlaces.swift
//  EasyCatch
//
//  Where the selected files are (decision 54, Figma "Selection list"): one row per folder that holds selected files,
//  with the folder's name, its path from the listed folder, and how many are selected there. The selection bar opens
//  the list, and a row takes the panel to that folder. Pure logic, so it is unit-tested.
//

import Foundation

/// A folder in the sidebar list, as far as this logic needs to know it.
nonisolated struct ListedFolder: Equatable, Sendable {
    let id: UUID
    let url: URL
    /// The name the panel shows for it (its label, or the folder's own name).
    let name: String
}

nonisolated struct SelectionPlace: Equatable, Identifiable, Sendable {
    /// The folder the selected files are in.
    let folder: URL
    /// The listed folder that holds it: the one to switch the sidebar to.
    let listed: UUID
    let name: String
    /// The folders from the listed folder down to this folder's parent: empty for the listed folder itself.
    let path: [String]
    /// How many selected files are directly in this folder.
    let count: Int

    var id: URL { folder }
}

nonisolated enum SelectionPlaces {
    /// The rows, in the order the first file of each folder was picked. A file outside every listed folder is left
    /// out (the panel drops such files from the selection anyway). A folder inside two listed folders belongs to
    /// the deepest one.
    static func make(
        selected: [URL], listed: [ListedFolder], displayName: (URL) -> String = { $0.lastPathComponent }
    ) -> [SelectionPlace] {
        var order: [String] = []
        var rows: [String: (folder: URL, owner: ListedFolder, count: Int)] = [:]
        for file in selected {
            let folder = file.deletingLastPathComponent().standardizedFileURL
            let key = FolderPath.path(folder)
            if rows[key] != nil {
                rows[key]?.count += 1
            } else if let owner = owner(of: folder, in: listed) {
                order.append(key)
                rows[key] = (folder, owner, 1)
            }
        }

        let places = order.compactMap { key in rows[key] }.map { row -> SelectionPlace in
            let here = FolderPath.path(row.folder) == FolderPath.path(row.owner.url)
            let between = FolderPath.names(from: row.owner.url, to: row.folder.deletingLastPathComponent()) ?? []
            return SelectionPlace(
                folder: row.folder, listed: row.owner.id,
                name: here ? row.owner.name : displayName(row.folder),
                path: here ? [] : [row.owner.name] + between, count: row.count)
        }
        return separated(places, listed: listed, displayName: displayName)
    }

    private static func owner(of folder: URL, in listed: [ListedFolder]) -> ListedFolder? {
        listed
            .filter { FolderPath.path(folder) == FolderPath.path($0.url) || FolderPath.isInside(folder, $0.url) }
            .max { FolderPath.path($0.url).count < FolderPath.path($1.url).count }
    }

    /// Two rows that would read the same (two listed folders with the same name) get the folder they sit in
    /// in front of their path, so the list never shows two identical rows.
    private static func separated(
        _ places: [SelectionPlace], listed: [ListedFolder], displayName: (URL) -> String
    ) -> [SelectionPlace] {
        let reads = places.map { "\($0.name)|\($0.path.joined(separator: "/"))" }
        return zip(places, reads).map { place, read in
            guard reads.filter({ $0 == read }).count > 1,
                let owner = listed.first(where: { $0.id == place.listed })
            else { return place }
            let parent = displayName(owner.url.deletingLastPathComponent())
            return SelectionPlace(
                folder: place.folder, listed: place.listed, name: place.name, path: [parent] + place.path,
                count: place.count)
        }
    }
}
