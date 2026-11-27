//
//  AppearanceMode.swift
//  EasyCatch
//
//  Light, Dark or System (DESIGN_LANGUAGE §2). Set on the whole app, so the panel, the Settings window and the
//  Quick Look card all follow it. System follows macOS and switches live.
//

import AppKit

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    /// `nil` hands the choice back to macOS.
    var appearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }

    func apply() {
        NSApplication.shared.appearance = appearance
    }

    /// The saved choice, for launch.
    static var saved: AppearanceMode {
        UserDefaults.standard.string(forKey: PrefKey.appearance).flatMap(AppearanceMode.init(rawValue:)) ?? .system
    }
}
