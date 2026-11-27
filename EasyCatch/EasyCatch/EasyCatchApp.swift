//
//  EasyCatchApp.swift
//  EasyCatch
//
//  Menu-bar-only app: a `folder` icon in the menu bar opens the panel; Settings is its own window.
//  No Dock icon (`LSUIElement` in the build settings).
//

import SwiftUI

@main
struct EasyCatchApp: App {
    @State private var folders = FolderStore()
    @State private var catalog = Catalog()
    @State private var thumbnails = ThumbnailStore()
    @State private var selection = SelectionModel()
    @State private var preview = PreviewModel()
    @State private var openRequests = OpenRequests()
    @State private var dragState = DragState()
    @State private var sounds = SoundEffects()

    init() {
        // Before the first window, so the panel never opens in the wrong appearance.
        AppearanceMode.saved.apply()
    }

    var body: some Scene {
        MenuBarExtra("Easy Catch", systemImage: "folder") {
            PanelView()
                .environment(folders)
                .environment(catalog)
                .environment(thumbnails)
                .environment(selection)
                .environment(preview)
                .environment(openRequests)
                .environment(dragState)
                .environment(sounds)
                .accentTheme()
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(folders)
                .environment(selection)
                .accentTheme()
        }
    }
}
