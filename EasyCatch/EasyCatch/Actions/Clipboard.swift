//
//  Clipboard.swift
//  EasyCatch
//
//  Copy (⌘C, decision 32): one file URL per file on the clipboard, so a paste in Finder, Mail, Slack and so on brings
//  the files, not their names. Putting URLs on the clipboard does not touch the files themselves.
//

import AppKit

enum Clipboard {
    /// Replaces the clipboard with these files. Returns whether it worked.
    @discardableResult
    static func copy(_ urls: [URL], to pasteboard: NSPasteboard = .general) -> Bool {
        guard !urls.isEmpty else { return false }
        pasteboard.clearContents()
        return pasteboard.writeObjects(urls.map { $0 as NSURL })
    }
}
