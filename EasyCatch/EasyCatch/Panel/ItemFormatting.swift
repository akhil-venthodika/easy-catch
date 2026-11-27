//
//  ItemFormatting.swift
//  EasyCatch
//
//  How a file's details are written in the panel, and which SF Symbol stands for it. Pure functions, so they can be
//  tested with fixed dates and locales.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

nonisolated enum ItemFormatting {
    /// "3.2 MB", "148 KB", "0 bytes". Folders have no size: "--", as in Finder.
    static func size(_ bytes: Int?) -> String {
        guard let bytes else { return "--" }
        // macOS would write 0 as "Zero KB". ByteCountFormatter also writes "KB" as Finder does; `.formatted(.byteCount)` writes "kB".
        if bytes == 0 { return String(localized: "0 bytes") }
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }

    /// The date column of the list (reference screen 2): a time for today and yesterday ("9:12 AM"), a day and month
    /// for older files ("20 Nov"), with the year added when it isn't this year.
    static func listDate(
        _ date: Date, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current
    ) -> String {
        switch DateGroup.group(for: date, now: now, calendar: calendar) {
        case .today, .yesterday:
            return date.formatted(
                Date.FormatStyle(
                    date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone))
        case .previousSevenDays, .earlier:
            let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
            let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            return sameYear
                ? date.formatted(style.day().month(.abbreviated))
                : date.formatted(style.day().month(.abbreviated).year())
        }
    }

    /// The line under the name on the preview card (reference screen 7): "PDF document · 2.4 MB · Yesterday".
    /// Folders have no size, so that part is left out. The date is when the file was added, which is what the panel
    /// sorts and groups by.
    static func previewDetails(
        _ item: CatalogItem, now: Date = .now, calendar: Calendar = .current, locale: Locale = .current
    ) -> String {
        var parts = [item.kind]
        if let size = item.size { parts.append(Self.size(size)) }
        let date = item.dateAdded
        switch DateGroup.group(for: date, now: now, calendar: calendar) {
        case .today: parts.append(String(localized: "Today"))
        case .yesterday: parts.append(String(localized: "Yesterday"))
        case .previousSevenDays, .earlier: parts.append(listDate(date, now: now, calendar: calendar, locale: locale))
        }
        return parts.joined(separator: " · ")
    }

    /// The SF Symbol for a file in the list (reference screen 2, DESIGN_LANGUAGE §7.2).
    static func symbol(for item: CatalogItem) -> String {
        if item.isFolder { return "folder" }
        guard let type = item.contentType else { return "document" }
        if type.conforms(to: .image) { return "photo" }
        if type.conforms(to: .audio) { return "music.note" }
        if type.conforms(to: .movie) || type.conforms(to: .video) { return "film" }
        if type.conforms(to: .archive) { return "archivebox" }
        if type.conforms(to: .pdf) { return "richtext.page" }
        if type.conforms(to: .text) || type.conforms(to: .spreadsheet) || type.conforms(to: .presentation) {
            return "text.document"
        }
        return "document"
    }

    /// In the list only images get a small photo; every other kind keeps its symbol (reference screen 2).
    static func showsPhotoInList(_ item: CatalogItem) -> Bool {
        !item.isFolder && item.contentType?.conforms(to: .image) == true
    }

    /// "Name, Kind, Date" for VoiceOver (INTERACTION §9). Selection is added when selecting exists.
    static func accessibilityLabel(for item: CatalogItem, date: Date, now: Date = .now) -> String {
        let when = date.formatted(.relative(presentation: .named, unitsStyle: .wide))
        return "\(item.name), \(item.kind), \(when)"
    }
}
