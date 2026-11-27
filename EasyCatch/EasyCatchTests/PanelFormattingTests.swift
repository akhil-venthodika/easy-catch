//
//  PanelFormattingTests.swift
//  EasyCatchTests
//
//  How file details are written in the panel, the SF Symbols used, and the saved view choices.
//

import AppKit
import Foundation
import Testing
import UniformTypeIdentifiers

@testable import EasyCatch

struct ItemFormattingTests {
    private let calendar = utcCalendar()
    private var now: Date { date(2026, 11, 24, 15, calendar: calendar) }
    private let american = Locale(identifier: "en_US")
    private let british = Locale(identifier: "en_GB")

    /// macOS puts a narrow no-break space before AM and PM; compare with a normal one.
    private func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "\u{00A0}", with: " ")
    }

    private func listDate(_ date: Date, locale: Locale) -> String {
        plain(ItemFormatting.listDate(date, now: now, calendar: calendar, locale: locale))
    }

    // MARK: Size

    @Test func sizesAreWrittenAsFinderWritesThem() {
        #expect(plain(ItemFormatting.size(148_000)) == "148 KB")
        #expect(plain(ItemFormatting.size(3_200_000)) == "3.2 MB")
        #expect(plain(ItemFormatting.size(18_600_000)) == "18.6 MB")
        #expect(plain(ItemFormatting.size(52_300_000)) == "52.3 MB")
    }

    @Test func aFolderHasNoSize() {
        #expect(ItemFormatting.size(nil) == "--")
    }

    @Test func anEmptyFileIsZeroBytesNotZeroKB() {
        #expect(ItemFormatting.size(0) == "0 bytes")
    }

    // MARK: Date column

    @Test func todayAndYesterdayShowATime() {
        #expect(listDate(date(2026, 11, 24, 9, 12, calendar: calendar), locale: american) == "9:12 AM")
        #expect(listDate(date(2026, 11, 23, 18, 40, calendar: calendar), locale: american) == "6:40 PM")
    }

    @Test func olderFilesShowTheDayAndMonth() {
        #expect(listDate(date(2026, 11, 20, calendar: calendar), locale: american) == "Nov 20")
        #expect(listDate(date(2026, 11, 20, calendar: calendar), locale: british) == "20 Nov")
        #expect(listDate(date(2026, 3, 2, calendar: calendar), locale: british) == "2 Mar")
    }

    @Test func otherYearsAddTheYear() {
        #expect(listDate(date(2025, 11, 20, calendar: calendar), locale: american) == "Nov 20, 2025")
        #expect(listDate(date(2025, 11, 20, calendar: calendar), locale: british) == "20 Nov 2025")
    }

    // MARK: Preview card

    private func details(kind: String = "PDF document", size: Int? = 2_400_000, added: Date) -> String {
        let item = CatalogItem(url: URL(fileURLWithPath: "/tmp/a.pdf"), kind: kind, size: size, dateAdded: added)
        return plain(ItemFormatting.previewDetails(item, now: now, calendar: calendar, locale: american))
    }

    @Test func thePreviewLineHasKindSizeAndWhen() {
        #expect(details(added: date(2026, 11, 23, 18, calendar: calendar)) == "PDF document · 2.4 MB · Yesterday")
        #expect(details(added: date(2026, 11, 24, 9, calendar: calendar)) == "PDF document · 2.4 MB · Today")
    }

    @Test func olderFilesGetADayAndMonthOnThePreviewLine() {
        #expect(details(added: date(2026, 11, 20, calendar: calendar)) == "PDF document · 2.4 MB · Nov 20")
        #expect(details(added: date(2025, 11, 20, calendar: calendar)) == "PDF document · 2.4 MB · Nov 20, 2025")
    }

    @Test func aFolderHasNoSizeOnThePreviewLine() {
        #expect(
            details(kind: "Folder", size: nil, added: date(2026, 11, 23, 18, calendar: calendar))
                == "Folder · Yesterday")
    }

    @Test func aFutureDateShowsATimeLikeToday() {
        #expect(listDate(date(2027, 1, 1, 8, 5, calendar: calendar), locale: american) == "8:05 AM")
    }

    // MARK: Symbols

    private func symbol(_ type: UTType?, folder: Bool = false) -> String {
        ItemFormatting.symbol(for: CatalogItem(url: URL(fileURLWithPath: "/x"), contentType: type, isFolder: folder))
    }

    @Test func eachKindOfFileHasItsOwnSymbol() {
        #expect(symbol(.folder, folder: true) == "folder")
        #expect(symbol(.png) == "photo")
        #expect(symbol(.jpeg) == "photo")
        #expect(symbol(.heic) == "photo")
        #expect(symbol(.mp3) == "music.note")
        #expect(symbol(.quickTimeMovie) == "film")
        #expect(symbol(.mpeg4Movie) == "film")
        #expect(symbol(.zip) == "archivebox")
        #expect(symbol(.pdf) == "richtext.page")
        #expect(symbol(.plainText) == "text.document")
        #expect(symbol(.spreadsheet) == "text.document")
        #expect(symbol(.presentation) == "text.document")
    }

    @Test func anUnknownFileGetsTheGenericDocumentSymbol() {
        #expect(symbol(nil) == "document")
        #expect(symbol(.data) == "document")
    }

    @Test func aFolderOnDiskIsAFolderWhateverItsType() {
        #expect(symbol(nil, folder: true) == "folder")
    }

    @Test func everySymbolTheListUsesExistsOnThisMacOS() {
        let names = [
            "folder", "photo", "music.note", "film", "archivebox", "richtext.page", "text.document", "document",
            "square.grid.2x2", "list.bullet", "chevron.up.chevron.down", "chevron.up", "chevron.down",
        ]
        for name in names {
            #expect(
                NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil,
                "\(name) is not an SF Symbol here")
        }
    }

    // MARK: VoiceOver

    @Test func theSpokenLabelHasNameKindAndWhen() {
        let item = CatalogItem(url: URL(fileURLWithPath: "/x/Report.pdf"), kind: "PDF document")
        let label = ItemFormatting.accessibilityLabel(for: item, date: .now.addingTimeInterval(-3_600))
        #expect(label.hasPrefix("Report.pdf, PDF document, "))
        #expect(label.count > "Report.pdf, PDF document, ".count)
    }
}

@MainActor
struct ViewPreferencesTests {
    @Test func savedValuesKeepTheirSpelling() {
        // These strings are stored in UserDefaults. Renaming one would silently reset everyone's choice.
        #expect(ViewMode.allCases.map(\.rawValue) == ["grid", "list"])
        #expect(SortKey.allCases.map(\.rawValue) == ["name", "kind", "dateAdded", "dateModified", "size"])
        #expect([SortOrder.ascending, .descending].map(\.rawValue) == ["ascending", "descending"])
        #expect(
            [
                PrefKey.viewMode, PrefKey.sortKey, PrefKey.sortOrder, PrefKey.groupByDate, PrefKey.showPreviews,
                PrefKey.soundEffects, PrefKey.appearance, PrefKey.accent, PrefKey.lastFolder,
            ]
                == [
                    "viewMode", "sortKey", "sortOrder", "groupByDate", "showPreviews", "soundEffects", "appearance",
                    "accent", "lastFolderID",
                ])
    }

    @Test func everySortKeyHasADistinctTitle() {
        let titles = SortKey.allCases.map(\.title)
        #expect(Set(titles).count == titles.count)
        #expect(titles.allSatisfy { !$0.isEmpty })
        #expect(SortKey.dateAdded.title == "Date Added")
    }

    @Test func aFirstClickSortsTheNaturalWay() {
        #expect(SortKey.name.defaultOrder == .ascending)
        #expect(SortKey.kind.defaultOrder == .ascending)
        #expect(SortKey.dateAdded.defaultOrder == .descending)
        #expect(SortKey.dateModified.defaultOrder == .descending)
        #expect(SortKey.size.defaultOrder == .descending)
    }

    @Test func theViewModesHaveTheAgreedSymbols() {
        #expect(ViewMode.grid.symbol == "square.grid.2x2")
        #expect(ViewMode.list.symbol == "list.bullet")
    }
}
