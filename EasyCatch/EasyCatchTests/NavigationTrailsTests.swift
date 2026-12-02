//
//  NavigationTrailsTests.swift
//  EasyCatchTests
//
//  Where the user is inside each listed folder (decision 54): going in, going back, and what the app remembers.
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ path: String) -> URL { URL(fileURLWithPath: path, isDirectory: true) }

struct NavigationTrailsTests {
    private let id = UUID()
    private let other = UUID()
    private let root = u("/Users/test/Downloads")
    private var client: URL { root.appendingPathComponent("Client work", isDirectory: true) }
    private var shoot: URL { client.appendingPathComponent("Brand shoot", isDirectory: true) }
    private var finals: URL { shoot.appendingPathComponent("Final selects", isDirectory: true) }

    @Test func startsAtTheListedFolder() {
        let t = NavigationTrails()
        #expect(t.depth(for: id) == 0)
        #expect(t.trail(for: id).isEmpty)
        #expect(t.location(for: id, root: root) == root)
    }

    // MARK: Going in

    @Test func goingInShowsTheFolderAndGoingDeeperKeepsTheWay() {
        var t = NavigationTrails()
        let result1 = t.enter(client, in: id, root: root)
        #expect(result1)
        #expect(t.location(for: id, root: root) == client)
        let result2 = t.enter(shoot, in: id, root: root)
        #expect(result2)
        #expect(t.depth(for: id) == 2)
        #expect(t.trail(for: id) == [client, shoot])
        #expect(t.location(for: id, root: root) == shoot)
    }

    @Test func onlyAFolderDirectlyInsideWhereYouAreCanBeEntered() {
        var t = NavigationTrails()
        let result3 = t.enter(shoot, in: id, root: root)  // skips a level
        #expect(!result3)
        let result4 = t.enter(u("/Users/test/Desktop"), in: id, root: root)  // somewhere else
        #expect(!result4)
        #expect(t.depth(for: id) == 0)
        t.enter(client, in: id, root: root)
        let result5 = t.enter(u("/Users/test/Downloads/Invoices"), in: id, root: root)  // a sibling
        #expect(!result5)
        #expect(t.trail(for: id) == [client])
    }

    // MARK: Going back

    @Test func upGoesOneLevelAndStopsAtTheListedFolder() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        t.enter(shoot, in: id, root: root)
        t.up(in: id)
        #expect(t.location(for: id, root: root) == client)
        t.up(in: id)
        #expect(t.location(for: id, root: root) == root)
        t.up(in: id)
        #expect(t.depth(for: id) == 0)
    }

    @Test func goingToALevelOfThePathKeepsTheLevelsBeforeIt() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        t.enter(shoot, in: id, root: root)
        t.enter(finals, in: id, root: root)
        t.go(toDepth: 1, in: id)
        #expect(t.trail(for: id) == [client])
        t.go(toDepth: 0, in: id)
        #expect(t.depth(for: id) == 0)
    }

    @Test func goingToALevelBeyondTheTrailChangesNothing() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        t.go(toDepth: 1, in: id)
        t.go(toDepth: 5, in: id)
        #expect(t.trail(for: id) == [client])
    }

    @Test func resetGoesBackToTheListedFolder() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        t.reset(id)
        #expect(t.depth(for: id) == 0)
    }

    // MARK: Remembering

    @Test func everyListedFolderKeepsItsOwnTrail() {
        var t = NavigationTrails()
        let desktop = u("/Users/test/Desktop")
        t.enter(client, in: id, root: root)
        t.enter(desktop.appendingPathComponent("Projects", isDirectory: true), in: other, root: desktop)
        t.reset(id)
        #expect(t.depth(for: id) == 0)
        #expect(t.depth(for: other) == 1)
    }

    @Test func aFolderRemovedFromTheListLosesItsTrail() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        t.enter(client, in: other, root: root)
        t.keepOnly([other])
        #expect(t.depth(for: id) == 0)
        #expect(t.depth(for: other) == 1)
    }

    // MARK: Jumping

    @Test func showingAFolderInsideBuildsTheWholeWay() {
        var t = NavigationTrails()
        let result6 = t.show(finals, in: id, root: root)
        #expect(result6)
        #expect(t.trail(for: id) == [client, shoot, finals])
    }

    @Test func showingTheListedFolderGoesBackToIt() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        let result7 = t.show(root, in: id, root: root)
        #expect(result7)
        #expect(t.depth(for: id) == 0)
    }

    @Test func showingAFolderOutsideRefusesAndChangesNothing() {
        var t = NavigationTrails()
        t.enter(client, in: id, root: root)
        let result8 = t.show(u("/Users/test/Desktop/Projects"), in: id, root: root)
        #expect(!result8)
        #expect(t.trail(for: id) == [client])
    }

    // MARK: Folders that go away

    @Test func aMissingFolderTakesYouUpToTheNearestOneThatIsStillThere() {
        var t = NavigationTrails()
        t.show(finals, in: id, root: root)
        t.validate(id, exists: { $0 != finals && $0 != shoot })
        #expect(t.trail(for: id) == [client])
    }

    @Test func everythingMissingGoesBackToTheListedFolder() {
        var t = NavigationTrails()
        t.show(finals, in: id, root: root)
        t.validate(id, exists: { _ in false })
        #expect(t.depth(for: id) == 0)
    }

    @Test func whenEverythingIsThereNothingChanges() {
        var t = NavigationTrails()
        t.show(finals, in: id, root: root)
        let before = t
        t.validate(id, exists: { _ in true })
        #expect(t == before)
    }
}
