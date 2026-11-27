//
//  OpenFailureTests.swift
//  EasyCatchTests
//
//  When files can't be opened (found by the whole-branch review, 2026-11-26): the panel stays open and says so, instead
//  of closing as if everything had opened. The wording follows VOICE.md: what happened, with the user's own names and
//  exact numbers. A fake system stands in for the real one, so nothing is opened for real.
//

import Foundation
import Testing

@testable import EasyCatch

private func file(_ name: String) -> URL {
    URL(fileURLWithPath: "/Users/test/Downloads").appendingPathComponent(name)
}

@MainActor
struct OpenFailureMessageTests {
    @Test func oneFileThatFailsIsNamed() {
        let failure = OpenFailure(failed: [file("Report.pdf")], total: 1, attempt: 1)
        #expect(failure.message == "Couldn't open “Report.pdf”.")
    }

    @Test func severalFilesThatAllFailAreCounted() {
        let failure = OpenFailure(failed: [file("a"), file("b"), file("c")], total: 3, attempt: 1)
        #expect(failure.message == "Couldn't open 3 files.")
    }

    @Test func theNameIsTheOneThePanelShowsWhenThereIsOne() {
        let failure = OpenFailure(failed: [file("Report.pdf")], total: 1, attempt: 1, name: "Report")
        #expect(failure.message == "Couldn't open “Report”.")
    }

    @Test func someFailingIsSaidAsOutOfTheTotal() {
        #expect(
            OpenFailure(failed: [file("a"), file("b")], total: 5, attempt: 1).message == "Couldn't open 2 of 5 files.")
        #expect(OpenFailure(failed: [file("a")], total: 3, attempt: 1).message == "Couldn't open 1 of 3 files.")
    }
}

@MainActor
struct OpenRequestsFailureTests {
    let workspace = FakeWorkspace()

    final class Counter {
        var count = 0
    }

    private func files(_ count: Int) -> [URL] { (0..<count).map { file("f\($0)") } }

    @Test func filesThatCantBeOpenedAreReturnedInOrder() {
        workspace.refuse = [file("b"), file("d")]
        let failed = FileActions.openReportingFailures(
            [file("a"), file("b"), file("c"), file("d")], workspace: workspace)
        #expect(failed == [file("b"), file("d")])
        #expect(workspace.opened == [file("a"), file("b"), file("c"), file("d")])
    }

    @Test func aFailedOpenKeepsThePanelOpenAndRemembersWhichFiles() {
        workspace.refuse = [file("b")]
        let requests = OpenRequests()
        let closed = Counter()
        requests.request([file("a"), file("b"), file("c")], workspace: workspace, closePanel: { closed.count += 1 })

        #expect(closed.count == 0)
        #expect(requests.failure == OpenFailure(failed: [file("b")], total: 3, attempt: 1))
        // The others were still opened.
        #expect(workspace.opened == [file("a"), file("b"), file("c")])
    }

    @Test func everythingOpeningClosesThePanelAndLeavesNoMessage() {
        let requests = OpenRequests()
        let closed = Counter()
        requests.request([file("a"), file("b")], workspace: workspace, closePanel: { closed.count += 1 })

        #expect(closed.count == 1)
        #expect(requests.failure == nil)
    }

    @Test func aFailureAfterTheQuestionAboutManyFilesAlsoStays() {
        workspace.refuse = [file("f3")]
        let requests = OpenRequests()
        let closed = Counter()
        requests.request(files(25), workspace: workspace, closePanel: { closed.count += 1 })
        requests.confirm(workspace: workspace, closePanel: { closed.count += 1 })

        #expect(closed.count == 0)
        #expect(requests.failure == OpenFailure(failed: [file("f3")], total: 25, attempt: 1))
        #expect(!requests.isAsking)
    }

    @Test func theNameComesFromTheSameLookupAsThePanelShows() {
        workspace.refuse = [file("Report.pdf")]
        let requests = OpenRequests(displayName: { _ in "Report" })
        requests.request([file("Report.pdf")], workspace: workspace, closePanel: {})
        #expect(requests.failure?.name == "Report")
        #expect(requests.failure?.message == "Couldn't open “Report”.")
    }

    @Test func manyFilesNeedNoName() {
        workspace.refuse = [file("a"), file("b")]
        let requests = OpenRequests(displayName: { _ in "never asked" })
        requests.request([file("a"), file("b")], workspace: workspace, closePanel: {})
        #expect(requests.failure?.name == nil)
    }

    @Test func theSameFailureTwiceIsTwoAttempts() {
        workspace.refuse = [file("b")]
        let requests = OpenRequests()
        requests.request([file("b")], workspace: workspace, closePanel: {})
        let first = requests.failure
        requests.request([file("b")], workspace: workspace, closePanel: {})
        let second = requests.failure

        #expect(first?.failed == second?.failed)
        #expect(first?.attempt == 1)
        #expect(second?.attempt == 2)
        // Different values, so the screen sees a change and announces it again.
        #expect(first != second)
    }

    @Test func aNewRequestClearsTheEarlierMessage() {
        workspace.refuse = [file("b")]
        let requests = OpenRequests()
        requests.request([file("b")], workspace: workspace, closePanel: {})
        #expect(requests.failure != nil)

        requests.request([file("a")], workspace: workspace, closePanel: {})
        #expect(requests.failure == nil)
    }

    @Test func theMessageCanBeDismissed() {
        workspace.refuse = [file("b")]
        let requests = OpenRequests()
        requests.request([file("b")], workspace: workspace, closePanel: {})

        requests.dismissFailure()
        #expect(requests.failure == nil)
    }

    @Test func cancellingTheQuestionLeavesNoMessage() {
        let requests = OpenRequests()
        requests.request(files(25), workspace: workspace, closePanel: {})
        requests.cancel()
        #expect(requests.failure == nil)
    }
}
