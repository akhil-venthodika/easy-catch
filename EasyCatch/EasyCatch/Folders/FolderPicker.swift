//
//  FolderPicker.swift
//  EasyCatch
//
//  The macOS folder picker. Picking a folder is also the user's consent to access it (sandbox, decision 28).
//

import AppKit

enum FolderPicker {
    /// Shows the open panel for one folder. Returns `nil` if the user cancels.
    /// - Parameters:
    ///   - directory: where the panel opens. Opening it *at* a folder lets the user add that folder by
    ///     clicking Add Folder straight away (spike 6, Desktop).
    ///   - message: one line above the file list.
    static func chooseFolder(startingAt directory: URL? = nil, message: String? = nil) -> URL? {
        // A menu-bar-only app isn't active; without this the panel opens behind other windows (spike 2).
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.prompt = String(localized: "Add Folder")
        if let directory { panel.directoryURL = directory }
        if let message { panel.message = message }
        return panel.runModal() == .OK ? panel.url : nil
    }

    /// "Locate…" for a missing folder: opens the picker where the folder used to be (its parent, if that still exists).
    /// Used by the panel's folder-missing screen and by Settings → Folders.
    static func chooseNewLocation(for folder: Folder) -> URL? {
        let parent = URL(fileURLWithPath: folder.record.lastKnownPath).deletingLastPathComponent()
        let start = FileManager.default.fileExists(atPath: parent.path) ? parent : nil
        return chooseFolder(startingAt: start)
    }
}
