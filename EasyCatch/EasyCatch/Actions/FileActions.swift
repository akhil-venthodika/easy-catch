//
//  FileActions.swift
//  EasyCatch
//
//  The Actions layer (ARCHITECTURE §2): the MVP's only actions on files, Open and Show in Finder. Neither changes a
//  file. (Moving, renaming and trashing come later, each with a preview and Undo.)
//

import AppKit
import Observation

/// The part of the system these actions use, so they can be tested without opening real files.
@MainActor
protocol Workspace {
    func open(_ url: URL) -> Bool
    func reveal(_ urls: [URL])
}

extension NSWorkspace: Workspace {
    func reveal(_ urls: [URL]) { activateFileViewerSelecting(urls) }
}

nonisolated enum ActionTargets {
    /// What a menu command acts on (Finder's rule): the whole selection if the file you pointed at is part of it,
    /// otherwise just that file. Order follows the selection.
    static func resolve(clicked: URL, selected: [URL]) -> [URL] {
        selected.contains(clicked) ? selected : [clicked]
    }
}

@MainActor
enum FileActions {
    /// Finder asks before opening many files at once; so do we, with a card inside the panel (decision 45).
    static let confirmAbove = 20

    static func needsConfirmation(_ count: Int) -> Bool { count > confirmAbove }

    /// Opens each file in its default app (folders open in Finder) and returns the files that could not be opened, in
    /// order. Every file is tried, so one that fails never stops the rest. Asking first is `OpenRequests`' job, so this
    /// never asks.
    static func openReportingFailures(_ urls: [URL], workspace: any Workspace = NSWorkspace.shared) -> [URL] {
        urls.filter { !workspace.open($0) }
    }

    /// Shows the files selected in a Finder window.
    static func reveal(_ urls: [URL], workspace: any Workspace = NSWorkspace.shared) {
        guard !urls.isEmpty else { return }
        workspace.reveal(urls)
    }
}

/// Opening files from the panel: opens at once, or, above 20 files, waits for the card's answer (decision 45). Not a
/// system dialog: that opened behind the panel, and taking the keyboard would have closed the panel too.
@MainActor @Observable
final class OpenRequests {
    /// The files waiting for an answer. `nil` while nothing is being asked.
    private(set) var pending: [URL]?
    /// Files the last open could not open. While it is set the panel stays open and says so.
    private(set) var failure: OpenFailure?
    @ObservationIgnored private var attempts = 0
    /// The name the panel shows for a file (Finder's: hidden extensions stay hidden). Only a test replaces it.
    @ObservationIgnored private let displayName: (URL) -> String

    init(displayName: @escaping (URL) -> String = OpenRequests.systemDisplayName) {
        self.displayName = displayName
    }

    nonisolated static func systemDisplayName(_ url: URL) -> String {
        FileManager.default.displayName(atPath: url.path)
    }

    var isAsking: Bool { pending != nil }

    /// Open the files, then close the panel so the other app comes to the front (INTERACTION §2). If any file can't be
    /// opened, the panel stays and says which, so nothing fails silently.
    func request(
        _ urls: [URL], workspace: any Workspace = NSWorkspace.shared,
        closePanel: @MainActor () -> Void = PanelWindow.close
    ) {
        guard !urls.isEmpty else { return }
        failure = nil
        if FileActions.needsConfirmation(urls.count) {
            pending = urls
        } else {
            open(urls, workspace: workspace, closePanel: closePanel)
        }
    }

    /// "Open 25 Files": goes ahead.
    func confirm(workspace: any Workspace = NSWorkspace.shared, closePanel: @MainActor () -> Void = PanelWindow.close) {
        guard let urls = pending else { return }
        pending = nil
        open(urls, workspace: workspace, closePanel: closePanel)
    }

    /// "Cancel" or Esc: nothing opens and the panel stays.
    func cancel() { pending = nil }

    /// Forget the message: the selection changed, the panel closed or the user acted on it.
    func dismissFailure() { failure = nil }

    private func open(_ urls: [URL], workspace: any Workspace, closePanel: @MainActor () -> Void) {
        let failed = FileActions.openReportingFailures(urls, workspace: workspace)
        if failed.isEmpty {
            closePanel()
        } else {
            attempts += 1
            let name = urls.count == 1 ? displayName(failed[0]) : nil
            failure = OpenFailure(failed: failed, total: urls.count, attempt: attempts, name: name)
        }
    }
}

/// The menu bar panel's own window.
enum PanelWindow {
    /// Closes the panel, as after opening a file: the other app comes to the front (INTERACTION §2).
    @MainActor static func close() {
        NSApp.keyWindow?.close()
    }
}
