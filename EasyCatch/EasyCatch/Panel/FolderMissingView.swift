//
//  FolderMissingView.swift
//  EasyCatch
//
//  Shown in the file area when the selected folder can't be found (reference screen 5, INTERACTION §8).
//

import SwiftUI

struct FolderMissingView: View {
    @Environment(FolderStore.self) private var store
    let folder: Folder
    @State private var problem: String?

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: PanelMetrics.emptyStateSymbolSize))
                .foregroundStyle(StatusColor.warning)
                .accessibilityHidden(true)
            Text("Can't find “\(folder.name)”")
                .font(.title3)
                .fontWeight(.semibold)
                .padding(.top, Space.s4)
            Text("It may have been moved, renamed or deleted.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: PanelMetrics.emptyStateTextWidth)
                .padding(.top, Space.s2)
            HStack(spacing: Space.s2) {
                Button("Remove from List") { store.remove(folder.id) }
                Button("Locate…", action: locate)
                    .keyboardShortcut(.defaultAction)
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

    private func locate() {
        problem = nil
        guard let url = FolderPicker.chooseNewLocation(for: folder) else { return }
        do {
            try store.relocate(folder.id, to: url)
        } catch {
            problem = String(localized: "Couldn't use \(url.lastPathComponent): \(error.localizedDescription)")
        }
    }
}
