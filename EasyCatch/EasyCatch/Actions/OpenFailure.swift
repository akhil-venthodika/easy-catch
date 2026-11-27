//
//  OpenFailure.swift
//  EasyCatch
//
//  What to say when files can't be opened. VOICE.md: say what happened, use the user's own names, exact numbers.
//

import Foundation

struct OpenFailure: Equatable {
    /// The files that could not be opened, in the order they were asked for.
    let failed: [URL]
    /// How many files were asked for in all.
    let total: Int
    /// Which failed open this is. Opening the same files again fails the same way but is a new attempt, so the screen
    /// sees a change and says it again.
    let attempt: Int
    /// The name the panel shows for the file, when only one file was asked for (a hidden extension stays hidden).
    var name: String?

    /// "Couldn't open “Report.pdf”." · "Couldn't open 3 files." · "Couldn't open 2 of 5 files."
    var message: String {
        if total == 1, let shown = name ?? failed.first?.lastPathComponent {
            return String(localized: "Couldn't open “\(shown)”.")
        }
        if failed.count == total {
            return String(localized: "Couldn't open \(total) files.")
        }
        return String(localized: "Couldn't open \(failed.count) of \(total) files.")
    }
}
