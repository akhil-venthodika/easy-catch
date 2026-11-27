//
//  ViewPreferences.swift
//  EasyCatch
//
//  What the panel remembers between launches (INTERACTION §2: "reopens on the folder and view you last used").
//  One choice for every folder (decision 3). Settings → View gets controls for these later.
//

import Foundation

/// Keys in `UserDefaults`, used with `@AppStorage`.
enum PrefKey {
    static let viewMode = "viewMode"
    static let sortKey = "sortKey"
    static let sortOrder = "sortOrder"
    static let groupByDate = "groupByDate"
    /// Settings → View → Show previews: real thumbnails (on, the default) or the file's icon.
    static let showPreviews = "showPreviews"
    /// Settings → Sound → Play sound effects. Off unless switched on (decision 9).
    static let soundEffects = "soundEffects"
    /// Settings → Appearance: Light, Dark or System (`AppearanceMode`), and the accent color (`AccentChoice`).
    static let appearance = "appearance"
    static let accent = "accent"
    static let lastFolder = "lastFolderID"
}

/// Grid or list, one choice for every folder.
enum ViewMode: String, CaseIterable, Identifiable {
    case grid, list

    var id: String { rawValue }

    /// SF Symbols from DESIGN_LANGUAGE §7.2.
    var symbol: String {
        switch self {
        case .grid: "square.grid.2x2"
        case .list: "list.bullet"
        }
    }

    var title: String {
        switch self {
        case .grid: String(localized: "Grid")
        case .list: String(localized: "List")
        }
    }
}

extension SortKey: Identifiable {
    var id: String { rawValue }

    var title: String {
        switch self {
        case .name: String(localized: "Name")
        case .kind: String(localized: "Kind")
        case .dateAdded: String(localized: "Date Added")
        case .dateModified: String(localized: "Date Modified")
        case .size: String(localized: "Size")
        }
    }

    /// The direction a first click on this key sorts in: A to Z for names, newest and largest first for the rest.
    var defaultOrder: SortOrder {
        switch self {
        case .name, .kind: .ascending
        case .dateAdded, .dateModified, .size: .descending
        }
    }
}

extension SortOrder: Identifiable {
    var id: String { rawValue }

    var title: String {
        switch self {
        case .ascending: String(localized: "Ascending")
        case .descending: String(localized: "Descending")
        }
    }
}
