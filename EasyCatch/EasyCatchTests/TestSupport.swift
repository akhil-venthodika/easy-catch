//
//  TestSupport.swift
//  EasyCatchTests
//
//  Small helpers shared by the Catalog tests.
//

import Foundation

@testable import EasyCatch

/// A real folder in the test's temporary directory (inside the app's sandbox container), removed afterwards.
@MainActor
final class TempFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("EasyCatchTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func file(_ name: String, contents: String = "x") throws -> URL {
        let target = url.appendingPathComponent(name)
        try Data(contents.utf8).write(to: target)
        return target
    }

    @discardableResult
    func folder(_ name: String) throws -> URL {
        let target = url.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
        return target
    }
}

/// Polls until `condition` is true or `timeout` passes. Returns whether it became true.
@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: () -> Bool) async -> Bool {
    let end = ContinuousClock.now + timeout
    while ContinuousClock.now < end {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(20))
    }
    return condition()
}

/// An item with only the fields a test cares about.
nonisolated func makeItem(
    _ name: String, kind: String = "Document", folder: Bool = false, size: Int? = nil,
    added: Date = .distantPast, modified: Date = .distantPast, in parent: String = "/test"
) -> CatalogItem {
    CatalogItem(
        url: URL(fileURLWithPath: parent).appendingPathComponent(name), name: name, kind: kind, isFolder: folder,
        size: size, dateAdded: added, dateModified: modified)
}

/// A date from components, in the given calendar.
nonisolated func date(
    _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0, _ second: Int = 0,
    calendar: Calendar
) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

nonisolated func utcCalendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}
