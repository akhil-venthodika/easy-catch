//
//  CatalogSort.swift
//  EasyCatch
//
//  Sorting (lives in the Catalog, ARCHITECTURE §2) and the date groups of decision 19.
//  Pure functions, so every rule can be unit-tested with fixed dates.
//

import Foundation

/// The five pieces of metadata the Catalog keeps. Which of them the toolbar offers is settled when it is built.
nonisolated enum SortKey: String, CaseIterable, Sendable {
    case name, kind, dateAdded, dateModified, size
}

nonisolated enum SortOrder: String, Sendable {
    case ascending, descending
}

nonisolated struct CatalogSort: Equatable, Sendable {
    var key: SortKey
    var order: SortOrder

    /// Newest first: what the date groups (Today, Yesterday, …) read best with, and what the toolbar shows first.
    static let `default` = CatalogSort(key: .dateAdded, order: .descending)

    var isByDate: Bool { key == .dateAdded || key == .dateModified }
}

extension Sequence<CatalogItem> {
    /// Sorted by `sort`. Ties are broken by name (always A to Z, as in Finder), then by path, so the order never jumps around.
    nonisolated func sorted(by sort: CatalogSort) -> [CatalogItem] {
        sorted { a, b in
            var result = Self.compare(a, b, by: sort.key)
            if sort.order == .descending { result = result.reversed }
            if result != .orderedSame { return result == .orderedAscending }
            let byName = a.name.localizedStandardCompare(b.name)
            if byName != .orderedSame { return byName == .orderedAscending }
            return a.url.path < b.url.path
        }
    }

    private nonisolated static func compare(_ a: CatalogItem, _ b: CatalogItem, by key: SortKey) -> ComparisonResult {
        switch key {
        // `localizedStandardCompare` is Finder's rule: "File 2" comes before "File 10", case is ignored.
        case .name: a.name.localizedStandardCompare(b.name)
        case .kind: a.kind.localizedStandardCompare(b.kind)
        case .dateAdded: compare(a.dateAdded, b.dateAdded)
        case .dateModified: compare(a.dateModified, b.dateModified)
        // Folders have no size and sort as the smallest.
        case .size: compare(a.size ?? -1, b.size ?? -1)
        }
    }

    private nonisolated static func compare<T: Comparable>(_ a: T, _ b: T) -> ComparisonResult {
        a < b ? .orderedAscending : (a > b ? .orderedDescending : .orderedSame)
    }
}

extension ComparisonResult {
    fileprivate nonisolated var reversed: ComparisonResult {
        switch self {
        case .orderedAscending: .orderedDescending
        case .orderedDescending: .orderedAscending
        case .orderedSame: .orderedSame
        }
    }
}

// MARK: - Date groups

/// Decision 19. Calendar days, in the user's time zone:
/// - Today: today (and anything dated in the future, such as a file from a clock that was wrong).
/// - Yesterday: the day before.
/// - Previous 7 Days: the seven days before yesterday. Exactly seven, so the label is true. Finder's own cut-off was not checked.
/// - Earlier: everything older.
nonisolated enum DateGroup: String, CaseIterable, Sendable {
    case today, yesterday, previousSevenDays, earlier

    var title: String {
        switch self {
        case .today: String(localized: "Today")
        case .yesterday: String(localized: "Yesterday")
        case .previousSevenDays: String(localized: "Previous 7 Days")
        case .earlier: String(localized: "Earlier")
        }
    }

    static func group(for date: Date, now: Date, calendar: Calendar) -> DateGroup {
        let startOfToday = calendar.startOfDay(for: now)
        if date >= startOfToday { return .today }
        guard let startOfYesterday = calendar.date(byAdding: .day, value: -1, to: startOfToday),
            let startOfWeekBefore = calendar.date(byAdding: .day, value: -8, to: startOfToday)
        else { return .earlier }
        if date >= startOfYesterday { return .yesterday }
        if date >= startOfWeekBefore { return .previousSevenDays }
        return .earlier
    }
}

/// A run of items under one heading. `group` is `nil` when the list isn't grouped.
nonisolated struct CatalogSection: Identifiable, Equatable, Sendable {
    let group: DateGroup?
    let items: [CatalogItem]

    var id: String { group?.rawValue ?? "all" }
}

nonisolated enum CatalogSections {
    /// Sorts the items and, when sorted by a date and `groupByDate` is on, splits them under Today · Yesterday ·
    /// Previous 7 Days · Earlier by the same date used for sorting. Empty groups are left out. The groups follow the
    /// sort order: newest group first when descending, oldest first when ascending.
    static func make(
        items: [CatalogItem], sort: CatalogSort, groupByDate: Bool, now: Date = .now,
        calendar: Calendar = .current
    ) -> [CatalogSection] {
        let sorted = items.sorted(by: sort)
        guard groupByDate, sort.isByDate else {
            return sorted.isEmpty ? [] : [CatalogSection(group: nil, items: sorted)]
        }

        let date: (CatalogItem) -> Date = sort.key == .dateAdded ? { $0.dateAdded } : { $0.dateModified }
        var buckets: [DateGroup: [CatalogItem]] = [:]
        for item in sorted {
            buckets[DateGroup.group(for: date(item), now: now, calendar: calendar), default: []].append(item)
        }
        let order = sort.order == .descending ? DateGroup.allCases : DateGroup.allCases.reversed()
        return order.compactMap { group in buckets[group].map { CatalogSection(group: group, items: $0) } }
    }
}
