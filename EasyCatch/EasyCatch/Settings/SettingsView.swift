//
//  SettingsView.swift
//  EasyCatch
//
//  The Settings window: one window with tabs General · Folders · View · Appearance · Sound (decision 48, Figma
//  reference screens 6 and 11), built tab by tab. The system draws the tab bar; each tab sets its own size, so the
//  window's height follows the tab.
//

import SwiftUI

enum SettingsTab: Hashable, CaseIterable {
    case general, folders, view, appearance, sound

    var title: String {
        switch self {
        case .general: String(localized: "General")
        case .folders: String(localized: "Folders")
        case .view: String(localized: "View")
        case .appearance: String(localized: "Appearance")
        case .sound: String(localized: "Sound")
        }
    }

    /// SF Symbols from the Figma tabs. The kit's `gear` is `gearshape` in the app (DESIGN_LANGUAGE §7.2).
    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .folders: "folder"
        case .view: "square.grid.2x2"
        case .appearance: "paintbrush"
        case .sound: "speaker.wave.3"
        }
    }
}

struct SettingsView: View {
    @State private var tab = SettingsTab.general

    var body: some View {
        TabView(selection: $tab) {
            ForEach(SettingsTab.allCases, id: \.self) { tab in
                content(for: tab)
                    .tabItem { Label(tab.title, systemImage: tab.symbol) }
                    .tag(tab)
            }
        }
    }

    @ViewBuilder private func content(for tab: SettingsTab) -> some View {
        switch tab {
        case .folders:
            FoldersSettingsView()
                .frame(width: SettingsMetrics.width, height: SettingsMetrics.foldersHeight)
        case .general:
            GeneralSettingsView()
                .frame(width: SettingsMetrics.width)
                .fixedSize(horizontal: false, vertical: true)
        case .appearance:
            AppearanceSettingsView()
                .frame(width: SettingsMetrics.width)
                .fixedSize(horizontal: false, vertical: true)
        case .sound:
            SoundSettingsView()
                .frame(width: SettingsMetrics.width)
                .fixedSize(horizontal: false, vertical: true)
        case .view:
            // No fixed height: the form is as tall as its rows, so the window follows (unverified until run).
            ViewSettingsView()
                .frame(width: SettingsMetrics.width)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
