//
//  Folder.swift
//  EasyCatch
//
//  A folder in the user's list: what is saved (FolderRecord) and what the app knows about it while running (Folder).
//

import Foundation

/// What is saved for each folder, in the user's order (ARCHITECTURE §3).
struct FolderRecord: Codable, Identifiable, Equatable {
    let id: UUID
    /// Security-scoped bookmark (decision 28).
    var bookmark: Data
    /// The user's own name for the folder. `nil` shows the folder's name.
    var label: String?
    /// Where the folder was last seen. Names a folder that can no longer be found.
    var lastKnownPath: String
}

enum FolderStatus: Equatable {
    case available
    /// The bookmark doesn't resolve, the folder is gone, or it is in the Trash.
    case missing
}

/// A folder as the app sees it right now.
struct Folder: Identifiable, Equatable {
    /// Changing where the folder was last seen asks for its name again; changing the label doesn't.
    var record: FolderRecord {
        didSet {
            if record.lastKnownPath != oldValue.lastKnownPath { ownName = Self.systemDisplayName(path) }
        }
    }
    /// The resolved location. `nil` when the folder is missing.
    var url: URL? {
        didSet { ownName = Self.systemDisplayName(path) }
    }
    var status: FolderStatus
    /// Whether security-scoped access was started for `url` (and must be stopped).
    var isAccessing = false

    var id: UUID { record.id }

    /// What the user sees: their label, or the folder's own name.
    var name: String { record.label ?? ownName }

    /// The folder's own name, as Finder shows it (also when it is missing: the last name it was seen with).
    /// Asked of the disk once, when the folder is built or its place changes, and not on every read: the sidebar and
    /// Settings read it while drawing, and a slow or ejected volume must not be able to stall that.
    private(set) var ownName: String

    /// - Parameter displayName: how a path's name is looked up; only a test replaces it.
    init(
        record: FolderRecord, url: URL?, status: FolderStatus, isAccessing: Bool = false,
        displayName: (String) -> String = Folder.systemDisplayName
    ) {
        self.record = record
        self.url = url
        self.status = status
        self.isAccessing = isAccessing
        self.ownName = displayName(url?.path ?? record.lastKnownPath)
    }

    nonisolated static func systemDisplayName(_ path: String) -> String {
        FileManager.default.displayName(atPath: path)
    }

    /// Where the folder is, or was last seen when it is missing.
    var path: String { url?.path ?? record.lastKnownPath }

    /// SF Symbol for the sidebar (reference screens): Downloads and Desktop get their own, everything else a folder.
    var symbol: String {
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        if standardized == RealHome.downloads.standardizedFileURL.path { return "arrow.down.circle" }
        if standardized == RealHome.desktop.standardizedFileURL.path { return "desktopcomputer" }
        return "folder"
    }
}

/// The user's real home folder. Inside the sandbox, `NSHomeDirectory()` is the app's container instead.
enum RealHome {
    static let url: URL = {
        if let entry = getpwuid(getuid()), let directory = entry.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: directory), isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }()

    static var downloads: URL { url.appendingPathComponent("Downloads", isDirectory: true) }
    static var desktop: URL { url.appendingPathComponent("Desktop", isDirectory: true) }
}
