//
//  AccentChoice.swift
//  EasyCatch
//
//  The accent colour (decision 14, DESIGN_LANGUAGE §3.2): "Follow system" or one of four curated colours, each with
//  a lighter shade in dark mode. Chosen in Settings → Appearance, stored by name in `UserDefaults`.
//

import AppKit
import SwiftUI

/// A colour as red, green and blue between 0 and 1 (sRGB).
struct RGB: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    init(hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }
}

enum AccentChoice: String, CaseIterable, Identifiable {
    /// The accent chosen in System Settings → Appearance: the default.
    case system
    case classicBlue
    case moss
    case vermilion
    case plum

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: String(localized: "Follow system")
        case .classicBlue: String(localized: "Classic Blue")
        case .moss: String(localized: "Moss")
        case .vermilion: String(localized: "Vermilion")
        case .plum: String(localized: "Plum")
        }
    }

    /// `accent.fill` (DESIGN_LANGUAGE §3.2): selected rows, the name pill, check marks, switches. `nil` for
    /// "Follow system", which has no colour of its own.
    var shades: (light: RGB, dark: RGB)? {
        switch self {
        case .system: nil
        case .classicBlue: (RGB(hex: 0x0F4C81), RGB(hex: 0x3474BA))
        case .moss: (RGB(hex: 0x3D6B2C), RGB(hex: 0x4A8034))
        case .vermilion: (RGB(hex: 0xB5391B), RGB(hex: 0xC8431F))
        case .plum: (RGB(hex: 0x6E3A8C), RGB(hex: 0x9852BC))
        }
    }

    /// The accent as a colour that follows the app's appearance (light or dark) on its own.
    var fill: Color {
        guard let shades else { return .accentColor }
        return Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                let rgb = isDark ? shades.dark : shades.light
                return NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
            })
    }

    /// For `.tint(_:)`: `nil` hands the tint back to the system accent.
    var tint: Color? { shades == nil ? nil : fill }
}

extension EnvironmentValues {
    /// The accent chosen in Settings → Appearance, set once at the top of the panel and of Settings.
    @Entry var accent = AccentChoice.system
}

/// Applies the chosen accent below it: system controls take it as their tint, our own views read it from the
/// environment.
private struct AccentTheme: ViewModifier {
    @AppStorage(PrefKey.accent) private var accent = AccentChoice.system

    func body(content: Content) -> some View {
        content
            .tint(accent.tint)
            .environment(\.accent, accent)
    }
}

extension View {
    func accentTheme() -> some View { modifier(AccentTheme()) }
}
