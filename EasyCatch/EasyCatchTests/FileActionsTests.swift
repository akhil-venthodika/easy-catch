//
//  FileActionsTests.swift
//  EasyCatchTests
//
//  Open (with the question above 20 files), Show in Finder, the right-click targets and where Quick Look starts. A fake system stands in for the real
//  one, so nothing is opened for real.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ name: String) -> URL { URL(fileURLWithPath: "/Users/test/Downloads").appendingPathComponent(name) }

@MainActor
final class FakeWorkspace: Workspace {
    private(set) var opened: [URL] = []
    private(set) var revealed: [[URL]] = []
    var refuse: Set<URL> = []

    func open(_ url: URL) -> Bool {
        opened.append(url)
        return !refuse.contains(url)
    }

    func reveal(_ urls: [URL]) { revealed.append(urls) }
}

struct ActionTargetsTests {
    @Test func aFileInsideTheSelectionActsOnTheWholeSelection() {
        let selected = [u("a"), u("b"), u("c")]
        #expect(ActionTargets.resolve(clicked: u("b"), selected: selected) == selected)
    }

    @Test func aFileOutsideTheSelectionActsAlone() {
        #expect(ActionTargets.resolve(clicked: u("z"), selected: [u("a"), u("b")]) == [u("z")])
    }

    @Test func withNothingSelectedItActsOnTheFilePointedAt() {
        #expect(ActionTargets.resolve(clicked: u("a"), selected: []) == [u("a")])
    }

    @Test func theOrderOfTheSelectionIsKept() {
        let selected = [u("c"), u("a"), u("b")]
        #expect(ActionTargets.resolve(clicked: u("a"), selected: selected) == selected)
    }
}

@MainActor
struct FileActionsTests {
    let workspace = FakeWorkspace()

    @Test func everyFileIsOpened() {
        let failed = FileActions.openReportingFailures([u("a"), u("b")], workspace: workspace)
        #expect(workspace.opened == [u("a"), u("b")])
        #expect(failed.isEmpty)
    }

    @Test func fileThatCantBeOpenedIsReturnedAndTheRestStillOpen() {
        workspace.refuse = [u("b")]
        let failed = FileActions.openReportingFailures([u("a"), u("b"), u("c")], workspace: workspace)
        #expect(workspace.opened == [u("a"), u("b"), u("c")])
        #expect(failed == [u("b")])
    }

    @Test func nothingToOpenDoesNothing() {
        #expect(FileActions.openReportingFailures([], workspace: workspace).isEmpty)
        #expect(workspace.opened.isEmpty)
    }

    @Test func onlyMoreThanTwentyFilesNeedAnAnswer() {
        #expect(!FileActions.needsConfirmation(20))
        #expect(FileActions.needsConfirmation(21))
    }

    @Test func showInFinderPassesAllTheFilesTogether() {
        FileActions.reveal([u("a"), u("b")], workspace: workspace)
        #expect(workspace.revealed == [[u("a"), u("b")]])
    }

    @Test func showInFinderWithNothingDoesNothing() {
        FileActions.reveal([], workspace: workspace)
        #expect(workspace.revealed.isEmpty)
    }
}

@MainActor
struct OpenRequestsTests {
    let workspace = FakeWorkspace()
    var closed = Counter()

    final class Counter {
        var count = 0
    }

    private func files(_ count: Int) -> [URL] { (0..<count).map { u("f\($0)") } }

    @Test func twentyFilesOpenAtOnceAndTheNextOneClosesThePanel() {
        let requests = OpenRequests()
        let closed = self.closed
        requests.request(files(20), workspace: workspace, closePanel: { closed.count += 1 })
        #expect(workspace.opened.count == 20)
        #expect(closed.count == 1)
        #expect(!requests.isAsking)
    }

    @Test func moreThanTwentyWaitForTheCardAndOpenNothingYet() {
        let requests = OpenRequests()
        let closed = self.closed
        requests.request(files(25), workspace: workspace, closePanel: { closed.count += 1 })
        #expect(requests.pending?.count == 25)
        #expect(workspace.opened.isEmpty)
        #expect(closed.count == 0)
    }

    @Test func openingAfterTheQuestionOpensEverythingAndClosesThePanel() {
        let requests = OpenRequests()
        let closed = self.closed
        requests.request(files(25), workspace: workspace, closePanel: { closed.count += 1 })
        requests.confirm(workspace: workspace, closePanel: { closed.count += 1 })
        #expect(workspace.opened.count == 25)
        #expect(closed.count == 1)
        #expect(!requests.isAsking)
    }

    @Test func cancelOpensNothingAndKeepsThePanel() {
        let requests = OpenRequests()
        let closed = self.closed
        requests.request(files(25), workspace: workspace, closePanel: { closed.count += 1 })
        requests.cancel()
        #expect(workspace.opened.isEmpty)
        #expect(closed.count == 0)
        #expect(!requests.isAsking)
    }

    @Test func confirmingWithNoQuestionDoesNothing() {
        let requests = OpenRequests()
        let closed = self.closed
        requests.confirm(workspace: workspace, closePanel: { closed.count += 1 })
        #expect(workspace.opened.isEmpty)
        #expect(closed.count == 0)
    }

    @Test func noFilesIsNotAQuestionAndNotAnOpen() {
        let requests = OpenRequests()
        let closed = self.closed
        requests.request([], workspace: workspace, closePanel: { closed.count += 1 })
        #expect(!requests.isAsking)
        #expect(closed.count == 0)
    }
}
