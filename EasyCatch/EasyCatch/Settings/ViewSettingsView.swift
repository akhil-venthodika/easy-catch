//
//  ViewSettingsView.swift
//  EasyCatch
//
//  Settings → View, step 1 (Figma reference screen 6, `38:3250`): Show previews, Sort by and Group by date. They
//  share the panel's `UserDefaults` keys, so a change here shows in the panel and the other way round.
//  Not built yet (step 2, each needs a decision first): Icon size, Show item info and the List columns group.
//

import SwiftUI

struct ViewSettingsView: View {
    @AppStorage(PrefKey.showPreviews) private var showPreviews = true
    @AppStorage(PrefKey.sortKey) private var sortKey = SortKey.dateAdded
    @AppStorage(PrefKey.sortOrder) private var sortOrder = SortOrder.descending
    @AppStorage(PrefKey.groupByDate) private var groupByDate = true

    /// Choosing a key here also takes that key's usual direction (names A to Z, dates newest first), as clicking a
    /// column heading does: this tab has no direction control of its own.
    private var sortKeyChoice: Binding<SortKey> {
        Binding(
            get: { sortKey },
            set: { newKey in
                guard newKey != sortKey else { return }
                sortKey = newKey
                sortOrder = newKey.defaultOrder
            })
    }

    /// Date groups only exist when sorted by a date (`CatalogSections`), so the switch is off-limits otherwise.
    private var groupingApplies: Bool { CatalogSort(key: sortKey, order: sortOrder).isByDate }

    var body: some View {
        Form {
            Section("Grid") {
                Toggle(isOn: $showPreviews) {
                    SettingLabel(
                        title: "Show previews",
                        detail: "Real thumbnails instead of file icons")
                }
            }
            Section("Sorting") {
                Picker("Sort by", selection: sortKeyChoice) {
                    ForEach(SortKey.allCases) { Text($0.title).tag($0) }
                }
                Toggle(isOn: $groupByDate) {
                    SettingLabel(
                        title: "Group by date",
                        detail: "Today, Yesterday, Previous 7 Days, Earlier")
                }
                .disabled(!groupingApplies)
            }
        }
        .formStyle(.grouped)
    }
}

/// A setting's name with a quiet line under it, as in the Figma rows. Shared by the Settings tabs.
struct SettingLabel: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
