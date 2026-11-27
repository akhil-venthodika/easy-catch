//
//  FolderSettingsRow.swift
//  EasyCatch
//
//  One row of Settings → Folders (Figma 75:3528, renaming in 78:3761): symbol, name and path, or the rename field
//  with its hint. What it shows and which actions are on come from `FolderRowContent`.
//

import SwiftUI

struct FolderSettingsRow: View {
    let content: FolderRowContent
    let isRenaming: Bool
    @Binding var draft: String
    var fieldFocused: FocusState<Bool>.Binding
    let onCommit: () -> Void
    let onCancel: () -> Void
    let onLocate: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void

    /// `.increased` while the row is selected in the active window (accent fill): text turns white, as in Figma.
    @Environment(\.backgroundProminence) private var prominence
    private var onAccent: Bool { prominence == .increased }

    var body: some View {
        HStack(spacing: SettingsMetrics.rowGap) {
            Image(systemName: content.symbol)
                .foregroundStyle(symbolStyle)
                .frame(width: SettingsMetrics.symbolWidth)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: SettingsMetrics.lineGap) {
                if isRenaming {
                    TextField("Name", text: $draft)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: SettingsMetrics.renameFieldWidth)
                        .focused(fieldFocused)
                        .onSubmit(onCommit)
                        .onExitCommand(perform: onCancel)
                        .onAppear { fieldFocused.wrappedValue = true }
                    Text(content.renameHint)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(content.title)
                        .font(.body)
                        .foregroundStyle(onAccent ? AnyShapeStyle(AccentStyle.onFill) : AnyShapeStyle(.primary))
                    Text(content.detail)
                        .font(.subheadline)
                        .foregroundStyle(detailStyle)
                }
            }
            .lineLimit(1)
            .truncationMode(.middle)
            Spacer(minLength: 0)
            if content.showsLocate {
                Button("Locate…", action: onLocate)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(.vertical, SettingsMetrics.rowVertical)
        .accessibilityElement(children: isRenaming ? .contain : .combine)
        .accessibilityActions {
            if content.showsLocate { Button("Locate…", action: onLocate) }
            if content.canMoveUp { Button("Move Up", action: onMoveUp) }
            if content.canMoveDown { Button("Move Down", action: onMoveDown) }
        }
    }

    private var symbolStyle: AnyShapeStyle {
        if onAccent { return AnyShapeStyle(AccentStyle.onFill) }
        return content.isMissing ? AnyShapeStyle(StatusColor.warning) : AnyShapeStyle(.primary)
    }

    private var detailStyle: AnyShapeStyle {
        if onAccent { return AnyShapeStyle(AccentStyle.onFill.opacity(SettingsMetrics.selectedDetailOpacity)) }
        return content.isMissing ? AnyShapeStyle(StatusColor.warning) : AnyShapeStyle(.secondary)
    }
}
