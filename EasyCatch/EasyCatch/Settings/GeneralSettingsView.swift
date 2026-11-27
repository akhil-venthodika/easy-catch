//
//  GeneralSettingsView.swift
//  EasyCatch
//
//  Settings → General (BRIEF): Launch at login and Quit Easy Catch (decision 36). Not drawn in Figma: it is the
//  same native grouped form as Settings → View.
//

import SwiftUI

struct GeneralSettingsView: View {
    @State private var login = LaunchAtLogin()

    private var launchAtLogin: Binding<Bool> {
        Binding(get: { login.isOn }, set: { login.set($0) })
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: launchAtLogin) {
                    SettingLabel(
                        title: "Launch at login",
                        detail: "Easy Catch opens in the menu bar when you log in")
                }
                if login.needsApproval {
                    LabeledContent("Allow Easy Catch in System Settings to launch at login.") {
                        Button("Open System Settings…", action: login.openSystemSettings)
                    }
                }
                if let problem = login.problem {
                    Text(problem)
                        .font(.caption)
                        .foregroundStyle(StatusColor.error)
                }
            }
            Section {
                Button("Quit Easy Catch") { NSApp.terminate(nil) }
            }
        }
        .formStyle(.grouped)
        .onAppear { login.refresh() }
        // The user may have changed it in System Settings while Easy Catch was in the background.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login.refresh()
        }
    }
}
