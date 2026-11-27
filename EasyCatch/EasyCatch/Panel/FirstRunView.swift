//
//  FirstRunView.swift
//  EasyCatch
//
//  Shown when no folders have been added (decision 21, reference screen 4). Downloads and Desktop are suggested
//  and ticked. Each still needs macOS's confirmation: Downloads through the system prompt (its entitlement),
//  Desktop through the folder picker, opened at Desktop (spike 6).
//

import SwiftUI

struct FirstRunView: View {
    @Environment(FolderStore.self) private var store
    @State private var addDownloads = true
    @State private var addDesktop = true
    @State private var problem: String?

    private var count: Int { (addDownloads ? 1 : 0) + (addDesktop ? 1 : 0) }

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "folder.badge.plus")
                .font(.system(size: PanelMetrics.emptyStateSymbolSize))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Pick the folders you grab files from")
                .font(.title3)
                .fontWeight(.semibold)
                .padding(.top, Space.s4)
            suggestions
                .padding(.top, Space.s5)
            Text("macOS will ask you to confirm access.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, Space.s2)
            HStack(spacing: Space.s2) {
                Button("Choose Another Folder…", action: chooseAnother)
                Button(addTitle, action: addSuggested)
                    .keyboardShortcut(.defaultAction)
                    .disabled(count == 0)
            }
            .padding(.top, Space.s5)
            if let problem {
                Text(problem)
                    .font(.caption)
                    .foregroundStyle(StatusColor.error)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: PanelMetrics.emptyStateTextWidth)
                    .padding(.top, Space.s3)
            }
        }
        .padding(.bottom, PanelMetrics.emptyStateBottomInset)
    }

    private var suggestions: some View {
        VStack(spacing: 0) {
            suggestion("Downloads", systemImage: "arrow.down.circle", isOn: $addDownloads)
            Divider()
            suggestion("Desktop", systemImage: "desktopcomputer", isOn: $addDesktop)
        }
        .frame(width: PanelMetrics.suggestionsWidth)
        .background(Surface.alternating, in: .rect(cornerRadius: Radius.group))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.group)
                .strokeBorder(Surface.separator, lineWidth: PanelMetrics.hairline)
        }
    }

    private func suggestion(_ name: LocalizedStringKey, systemImage: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Label(name, systemImage: systemImage)
        }
        .toggleStyle(.checkbox)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s3)
        .padding(.vertical, Space.s2)
    }

    /// "Add 2 Folders", "Add 1 Folder", and "Add Folders" (disabled) when nothing is ticked (VOICE.md).
    private var addTitle: String {
        switch count {
        case 1: String(localized: "Add 1 Folder")
        case 2: String(localized: "Add 2 Folders")
        default: String(localized: "Add Folders")
        }
    }

    // MARK: Actions

    private func addSuggested() {
        problem = nil
        if addDownloads {
            do {
                try store.add(RealHome.downloads)
            } catch {
                problem = String(localized: "Couldn't add Downloads: \(error.localizedDescription)")
            }
        }
        if addDesktop,
            let url = FolderPicker.chooseFolder(
                startingAt: RealHome.desktop,
                message: String(localized: "Click Add Folder to show your Desktop in Easy Catch."))
        {
            add(url)
        }
    }

    private func chooseAnother() {
        problem = nil
        if let url = FolderPicker.chooseFolder() { add(url) }
    }

    private func add(_ url: URL) {
        do {
            try store.add(url)
        } catch {
            problem = String(localized: "Couldn't add \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }
}
