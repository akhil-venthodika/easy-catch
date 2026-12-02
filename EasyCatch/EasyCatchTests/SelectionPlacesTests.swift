//
//  SelectionPlacesTests.swift
//  EasyCatchTests
//
//  Where the selected files are (decision 54, "Selection list"): one row per folder, its path from the listed folder,
//  and how many are selected there. Also the new rule that a selected file stays when it is deeper than the listed
//  folder (`Selection.keepOnly`).
//

import Foundation
import Testing

@testable import EasyCatch

private func u(_ path: String) -> URL { URL(fileURLWithPath: path) }

struct SelectionPlacesTests {
    private let downloadsID = UUID()
    private let desktopID = UUID()
    private var downloads: ListedFolder {
        ListedFolder(id: downloadsID, url: u("/Users/test/Downloads"), name: "Downloads")
    }
    private var desktop: ListedFolder { ListedFolder(id: desktopID, url: u("/Users/test/Desktop"), name: "Desktop") }

    private let finals = "/Users/test/Downloads/Client work/Brand shoot/Final selects"

    @Test func filesDirectlyInAListedFolderMakeOneRowNamedLikeIt() {
        let places = SelectionPlaces.make(
            selected: [u("/Users/test/Downloads/a.png"), u("/Users/test/Downloads/b.png")], listed: [downloads])
        #expect(places.count == 1)
        #expect(places[0].name == "Downloads")
        #expect(places[0].path.isEmpty)
        #expect(places[0].count == 2)
        #expect(places[0].listed == downloadsID)
        #expect(FolderPath.path(places[0].folder) == "/Users/test/Downloads")
    }

    @Test func aFileInAFolderOpenedInsideShowsTheWayFromTheListedFolder() {
        let places = SelectionPlaces.make(selected: [u(finals + "/a.png"), u(finals + "/b.png")], listed: [downloads])
        #expect(places.count == 1)
        #expect(places[0].name == "Final selects")
        #expect(places[0].path == ["Downloads", "Client work", "Brand shoot"])
        #expect(places[0].count == 2)
        #expect(FolderPath.path(places[0].folder) == finals)
    }

    @Test func aFolderRightInsideTheListedFolderHasOnlyTheListedFolderInItsPath() {
        let places = SelectionPlaces.make(selected: [u("/Users/test/Downloads/Invoices/x.pdf")], listed: [downloads])
        #expect(places[0].name == "Invoices")
        #expect(places[0].path == ["Downloads"])
    }

    @Test func theDesignsTwoRowsCome() {
        let selected = [u(finals + "/a.png"), u(finals + "/b.png"), u("/Users/test/Downloads/Invoices/x.pdf")]
        let places = SelectionPlaces.make(selected: selected, listed: [downloads])
        #expect(places.map(\.name) == ["Final selects", "Invoices"])
        #expect(places.map(\.count) == [2, 1])
    }

    @Test func rowsFollowTheOrderTheFirstFileOfEachFolderWasPicked() {
        let selected = [
            u("/Users/test/Downloads/Invoices/x.pdf"), u(finals + "/a.png"), u("/Users/test/Downloads/Invoices/y.pdf"),
        ]
        let places = SelectionPlaces.make(selected: selected, listed: [downloads])
        #expect(places.map(\.name) == ["Invoices", "Final selects"])
        #expect(places.map(\.count) == [2, 1])
    }

    @Test func filesInTwoListedFoldersGiveRowsThatSayWhichSidebarFolderToGoTo() {
        let selected = [u("/Users/test/Desktop/a.png"), u("/Users/test/Downloads/b.png")]
        let places = SelectionPlaces.make(selected: selected, listed: [downloads, desktop])
        #expect(places.map(\.listed) == [desktopID, downloadsID])
    }

    @Test func aFolderInsideTwoListedFoldersBelongsToTheDeeperOne() {
        let inner = ListedFolder(id: UUID(), url: u("/Users/test/Downloads/Client work"), name: "Client work")
        let places = SelectionPlaces.make(
            selected: [u("/Users/test/Downloads/Client work/Brand shoot/a.png")], listed: [downloads, inner])
        #expect(places[0].listed == inner.id)
        #expect(places[0].path == ["Client work"])
        #expect(places[0].name == "Brand shoot")
    }

    @Test func aFileOutsideEveryListedFolderIsLeftOut() {
        let places = SelectionPlaces.make(selected: [u("/Users/test/Documents/a.png")], listed: [downloads])
        #expect(places.isEmpty)
    }

    @Test func nothingSelectedGivesNoRows() {
        #expect(SelectionPlaces.make(selected: [], listed: [downloads]).isEmpty)
    }

    @Test func twoListedFoldersWithTheSameNameAreToldApartByTheFolderTheySitIn() {
        let work = ListedFolder(id: UUID(), url: u("/Users/test/Work/Photos"), name: "Photos")
        let home = ListedFolder(id: UUID(), url: u("/Users/test/Home/Photos"), name: "Photos")
        let places = SelectionPlaces.make(
            selected: [u("/Users/test/Work/Photos/a.png"), u("/Users/test/Home/Photos/b.png")], listed: [work, home])
        #expect(places.map(\.path) == [["Work"], ["Home"]])
        #expect(places.map(\.name) == ["Photos", "Photos"])
    }

    @Test func foldersNamedTheSameInDifferentPlacesNeedNoExtraHelp() {
        let selected = [u("/Users/test/Downloads/A/Raw/x.png"), u("/Users/test/Downloads/B/Raw/y.png")]
        let places = SelectionPlaces.make(selected: selected, listed: [downloads])
        #expect(places.map(\.path) == [["Downloads", "A"], ["Downloads", "B"]])
    }

    @Test func nameCasesComeFromTheCallerSoTheUserSeesFindersNames() {
        let places = SelectionPlaces.make(
            selected: [u("/Users/test/Downloads/Client work/a.png")], listed: [downloads],
            displayName: { $0.lastPathComponent.uppercased() })
        #expect(places[0].name == "CLIENT WORK")
    }

    // MARK: A selected file deeper than the listed folder stays selected

    @Test func aFileDeeperThanAListedFolderStaysSelected() {
        var s = Selection()
        let deep = u(finals + "/a.png")
        s.click(deep)
        s.keepOnly(inFolders: [u("/Users/test/Downloads")])
        #expect(s.items == [deep])
    }

    @Test func aFileInAFolderThatIsOnlyNamedLikeAListedFolderIsDropped() {
        var s = Selection()
        s.click(u("/Users/test/Downloads2/a.png"))
        s.keepOnly(inFolders: [u("/Users/test/Downloads")])
        #expect(s.isEmpty)
    }

    @Test func removingAListedFolderDropsItsDeepFilesButNotTheOthers() {
        var s = Selection()
        let deep = u(finals + "/a.png")
        let onDesktop = u("/Users/test/Desktop/b.png")
        s.click(deep)
        s.toggle(onDesktop)
        s.keepOnly(inFolders: [u("/Users/test/Desktop")])
        #expect(s.items == [onDesktop])
    }
}
