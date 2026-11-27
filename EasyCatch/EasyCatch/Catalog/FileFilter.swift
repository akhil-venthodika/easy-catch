//
//  FileFilter.swift
//  EasyCatch
//
//  Which entries the panel never shows (decision 30): hidden files, and files a browser is still downloading,
//  so a download appears once it is finished instead of flashing in and out under a temporary name.
//

import Foundation

nonisolated enum FileFilter {
    /// Extensions of files that are still being written. `crdownload` is Chrome's, seen in spike 5.
    /// `download` (Safari) and `part` (Firefox) are from memory and still to be confirmed.
    static let partialDownloadExtensions: Set<String> = ["crdownload", "download", "part"]

    static func isVisible(name: String) -> Bool {
        if name.hasPrefix(".") { return false }
        let fileExtension = (name as NSString).pathExtension.lowercased()
        return !partialDownloadExtensions.contains(fileExtension)
    }
}
