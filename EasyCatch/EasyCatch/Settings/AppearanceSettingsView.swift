//
//  AppearanceSettingsView.swift
//  EasyCatch
//
//  Settings → Appearance (Figma reference screen 6, `38:3535`): Light / Dark / System, and the accent color. Both are
//  saved in `UserDefaults`; the mode is applied to the whole app here and at launch, the accent by `accentTheme()`.
//

import SwiftUI

struct AppearanceSettingsView: View {
    @AppStorage(PrefKey.appearance) private var mode = AppearanceMode.system
    @AppStorage(PrefKey.accent) private var accent = AccentChoice.system

    var body: some View {
        Form {
            Section("Appearance") {
                LabeledContent {
                    Picker("Mode", selection: $mode) {
                        ForEach(AppearanceMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: SettingsMetrics.modePickerWidth)
                } label: {
                    SettingLabel(title: "Mode", detail: "System follows your Mac's setting")
                }
            }
            Section("Accent color") {
                LabeledContent {
                    HStack(spacing: SettingsMetrics.swatchGap) {
                        ForEach(AccentChoice.allCases) { choice in
                            AccentSwatch(choice: choice, isSelected: choice == accent) { accent = choice }
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Accent color")
                } label: {
                    SettingLabel(title: "Accent", detail: LocalizedStringKey(accent.title))
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: mode) { _, newMode in newMode.apply() }
    }
}

/// One accent to pick: a dot in the accent's color (a color wheel for "Follow system"), with a ring around the
/// chosen one.
private struct AccentSwatch: View {
    let choice: AccentChoice
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                dot.frame(width: SettingsMetrics.swatchDot, height: SettingsMetrics.swatchDot)
                if isSelected {
                    Circle()
                        .strokeBorder(ring, lineWidth: SettingsMetrics.swatchRing)
                        .frame(width: SettingsMetrics.swatchSize, height: SettingsMetrics.swatchSize)
                }
            }
            .frame(width: SettingsMetrics.swatchSize, height: SettingsMetrics.swatchSize)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var dot: some View {
        if choice == .system {
            Circle().fill(
                AngularGradient(colors: [.red, .orange, .yellow, .green, .blue, .purple, .red], center: .center))
        } else {
            Circle().fill(choice.fill)
        }
    }

    private var ring: AnyShapeStyle {
        choice == .system ? AnyShapeStyle(.secondary) : AnyShapeStyle(choice.fill)
    }
}
