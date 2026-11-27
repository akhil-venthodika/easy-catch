//
//  CatalogSortTests.swift
//  EasyCatchTests
//
//  Hidden and partial files, sorting, and date groups.
//  Dates are fixed, so the tests give the same answer on any day and in any time zone.
//

import Foundation
import Testing

@testable import EasyCatch

// MARK: - File filter (decision 30)

struct FileFilterTests {
    @Test(arguments: [".DS_Store", ".hidden", ".com.google.Chrome.hKbjNc", "..", ".localized"])
    func hiddenFilesAreLeftOut(name: String) {
        #expect(!FileFilter.isVisible(name: name))
    }

    @Test(arguments: [
        "Unconfirmed 774046.crdownload", "movie.mp4.crdownload", "archive.zip.download", "big.iso.part",
        "SHOUTING.CRDOWNLOAD", "Mixed.Part",
    ])
    func partialDownloadsAreLeftOut(name: String) {
        #expect(!FileFilter.isVisible(name: name))
    }

    @Test(arguments: [
        "Report.pdf", "photo.png", "notes", "Archive.zip", "download.txt", "part-1.mp4", "crdownload", "my.part.pdf",
        "Easy Catch.app", "Screenshot 2026-11-24 at 14.32.png",
    ])
    func everythingElseStays(name: String) {
        #expect(FileFilter.isVisible(name: name))
    }
}

// MARK: - Sorting

struct CatalogSortTests {
    private func names(_ items: [CatalogItem], _ sort: CatalogSort) -> [String] {
        items.sorted(by: sort).map(\.name)
    }

    @Test func defaultIsNewestFirstByDateAdded() {
        #expect(CatalogSort.default == CatalogSort(key: .dateAdded, order: .descending))
    }

    @Test func nameFollowsFindersRules() {
        let items = ["File 10", "file 2", "File 1", "Beta", "alpha"].map { makeItem($0) }
        #expect(names(items, .init(key: .name, order: .ascending)) == ["alpha", "Beta", "File 1", "file 2", "File 10"])
        #expect(
            names(items, .init(key: .name, order: .descending)) == ["File 10", "file 2", "File 1", "Beta", "alpha"])
    }

    @Test func dateAddedAndDateModifiedAreSeparate() {
        let calendar = utcCalendar()
        let items = [
            makeItem(
                "old added, new modified", added: date(2026, 1, 1, calendar: calendar),
                modified: date(2026, 11, 1, calendar: calendar)),
            makeItem(
                "new added, old modified", added: date(2026, 11, 1, calendar: calendar),
                modified: date(2026, 1, 1, calendar: calendar)),
        ]
        #expect(
            names(items, .init(key: .dateAdded, order: .descending)) == [
                "new added, old modified", "old added, new modified",
            ])
        #expect(
            names(items, .init(key: .dateModified, order: .descending)) == [
                "old added, new modified", "new added, old modified",
            ])
        #expect(
            names(items, .init(key: .dateModified, order: .ascending)) == [
                "new added, old modified", "old added, new modified",
            ])
    }

    @Test func sizeSortsFoldersAsSmallest() {
        let items = [
            makeItem("big", size: 9_000), makeItem("Folder", folder: true, size: nil), makeItem("small", size: 10),
        ]
        #expect(names(items, .init(key: .size, order: .ascending)) == ["Folder", "small", "big"])
        #expect(names(items, .init(key: .size, order: .descending)) == ["big", "small", "Folder"])
    }

    @Test func kindSortsByTheKindName() {
        let items = [
            makeItem("a", kind: "PNG image"), makeItem("b", kind: "Folder"), makeItem("c", kind: "PDF document"),
        ]
        #expect(names(items, .init(key: .kind, order: .ascending)) == ["b", "c", "a"])
    }

    @Test func tiesAreBrokenByNameAndStayAZEvenWhenDescending() {
        let same = Date(timeIntervalSince1970: 1_800_000_000)
        let items = ["zeta", "Alpha", "mid"].map { makeItem($0, size: 5, added: same) }
        #expect(names(items, .init(key: .dateAdded, order: .descending)) == ["Alpha", "mid", "zeta"])
        #expect(names(items, .init(key: .size, order: .descending)) == ["Alpha", "mid", "zeta"])
    }

    @Test func sameNameInTwoPlacesStillHasOneOrder() {
        let a = makeItem("same.txt", in: "/a")
        let b = makeItem("same.txt", in: "/b")
        let sort = CatalogSort(key: .name, order: .ascending)
        #expect([b, a].sorted(by: sort) == [a, b])
        #expect([a, b].sorted(by: sort) == [a, b])
    }

    @Test func emptyStaysEmpty() {
        #expect([CatalogItem]().sorted(by: .default).isEmpty)
    }
}

// MARK: - Date groups (decision 19)

struct DateGroupTests {
    /// Tuesday 24 November 2026, 15:00 UTC.
    private let calendar = utcCalendar()
    private var now: Date { date(2026, 11, 24, 15, calendar: calendar) }

    private func group(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0, _ second: Int = 0)
        -> DateGroup
    {
        DateGroup.group(
            for: date(year, month, day, hour, minute, second, calendar: calendar), now: now, calendar: calendar)
    }

    @Test func todayStartsAtMidnight() {
        #expect(group(2026, 11, 24, 0, 0, 0) == .today)
        #expect(group(2026, 11, 24, 14, 59, 59) == .today)
    }

    @Test func aDateInTheFutureCountsAsToday() {
        #expect(group(2026, 11, 24, 23, 59, 59) == .today)
        #expect(group(2027, 3, 1) == .today)
    }

    @Test func yesterdayIsTheWholePreviousDay() {
        #expect(group(2026, 11, 23, 23, 59, 59) == .yesterday)
        #expect(group(2026, 11, 23, 0, 0, 0) == .yesterday)
    }

    @Test func previousSevenDaysAreSevenDaysBeforeYesterday() {
        #expect(group(2026, 11, 22, 23, 59, 59) == .previousSevenDays)
        // 16 November is 8 days before today: the seventh day before yesterday, the oldest day still in the group.
        #expect(group(2026, 11, 16, 0, 0, 0) == .previousSevenDays)
    }

    @Test func olderThanThatIsEarlier() {
        #expect(group(2026, 11, 15, 23, 59, 59) == .earlier)
        #expect(group(2020, 1, 1) == .earlier)
        #expect(DateGroup.group(for: .distantPast, now: now, calendar: calendar) == .earlier)
    }

    @Test func groupsFollowTheUsersTimeZone() {
        // 20:00 UTC on the 23rd is 01:30 on the 24th in India: today there, yesterday in UTC.
        var india = Calendar(identifier: .gregorian)
        india.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let file = date(2026, 11, 23, 20, calendar: calendar)
        #expect(DateGroup.group(for: file, now: now, calendar: calendar) == .yesterday)
        #expect(DateGroup.group(for: file, now: now, calendar: india) == .today)
    }

    @Test func titlesMatchTheVoiceGuide() {
        #expect(DateGroup.allCases.map(\.title) == ["Today", "Yesterday", "Previous 7 Days", "Earlier"])
    }
}

struct CatalogSectionsTests {
    private let calendar = utcCalendar()
    private var now: Date { date(2026, 11, 24, 15, calendar: calendar) }

    private func items() -> [CatalogItem] {
        [
            makeItem("earlier", added: date(2026, 1, 5, calendar: calendar)),
            makeItem("today a", added: date(2026, 11, 24, 9, calendar: calendar)),
            makeItem("yesterday", added: date(2026, 11, 23, 9, calendar: calendar)),
            makeItem("today b", added: date(2026, 11, 24, 13, calendar: calendar)),
            makeItem("week", added: date(2026, 11, 20, 9, calendar: calendar)),
        ]
    }

    private func make(_ sort: CatalogSort, group: Bool = true, items: [CatalogItem]? = nil) -> [CatalogSection] {
        CatalogSections.make(items: items ?? self.items(), sort: sort, groupByDate: group, now: now, calendar: calendar)
    }

    @Test func newestFirstPutsTodayOnTop() {
        let sections = make(.init(key: .dateAdded, order: .descending))
        #expect(sections.map(\.group) == [.today, .yesterday, .previousSevenDays, .earlier])
        #expect(sections[0].items.map(\.name) == ["today b", "today a"])
    }

    @Test func oldestFirstPutsEarlierOnTop() {
        let sections = make(.init(key: .dateAdded, order: .ascending))
        #expect(sections.map(\.group) == [.earlier, .previousSevenDays, .yesterday, .today])
        #expect(sections[3].items.map(\.name) == ["today a", "today b"])
    }

    @Test func emptyGroupsAreLeftOut() {
        let onlyOld = [makeItem("old", added: date(2020, 1, 1, calendar: calendar))]
        #expect(make(.default, items: onlyOld).map(\.group) == [.earlier])
    }

    @Test func dateModifiedGroupsByTheModifiedDate() {
        let items = [
            makeItem(
                "a", added: date(2020, 1, 1, calendar: calendar), modified: date(2026, 11, 24, 8, calendar: calendar))
        ]
        #expect(make(.init(key: .dateModified, order: .descending), items: items).map(\.group) == [.today])
        #expect(make(.init(key: .dateAdded, order: .descending), items: items).map(\.group) == [.earlier])
    }

    @Test func switchedOffGivesOneUngroupedSection() {
        let sections = make(.default, group: false)
        #expect(sections.count == 1)
        #expect(sections[0].group == nil)
        #expect(sections[0].items.count == 5)
    }

    @Test func sortingByAnythingButADateIsNeverGrouped() {
        for key in [SortKey.name, .kind, .size] {
            let sections = make(.init(key: key, order: .ascending))
            #expect(sections.map(\.group) == [nil], "sorted by \(key)")
        }
    }

    @Test func nothingToShowGivesNoSections() {
        #expect(make(.default, items: []).isEmpty)
        #expect(make(.init(key: .name, order: .ascending), items: []).isEmpty)
    }

    @Test func everyItemAppearsExactlyOnce() {
        let all = make(.default).flatMap(\.items)
        #expect(Set(all.map(\.url)) == Set(items().map(\.url)))
        #expect(all.count == 5)
    }
}
