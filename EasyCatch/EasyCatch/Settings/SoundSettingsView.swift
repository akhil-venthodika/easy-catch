//
//  SoundSettingsView.swift
//  EasyCatch
//
//  Settings → Sound (SOUND.md §2): one switch, off by default. Not drawn in Figma: the same native grouped form as
//  General and View.
//

import SwiftUI

struct SoundSettingsView: View {
    @AppStorage(PrefKey.soundEffects) private var soundEffects = false

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $soundEffects) {
                    SettingLabel(
                        title: "Play sound effects",
                        detail: "When files are dropped")
                }
            }
        }
        .formStyle(.grouped)
    }
}
