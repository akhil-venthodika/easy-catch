//
//  PathHeader.swift
//  EasyCatch
//
//  The header inside a folder opened in the panel (decision 54, Figma "Subfolders"): a Back button, the path, and the
//  item count under it. The path shows the current folder and as many parents as fit; whatever does not fit becomes
//  "…", a menu of the hidden levels. `PathTrail` makes the variants, longest first, and `ViewThatFits` picks the first
//  that fits the room the toolbar leaves.
//

import SwiftUI

struct PathHeader: View {
    let folder: Folder
    var count: Text?

    @Environment(FolderNavigation.self) private var navigation

    var body: some View {
        let segments = PathTrail.segments(rootName: folder.name, trail: navigation.trail(for: folder.id))
        let parent = segments.dropLast().last?.name ?? folder.name
        HStack(spacing: Space.s2) {
            Button {
                navigation.up(in: folder.id)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.glass)
            .controlSize(.extraLarge)
            .accessibilityLabel(Text("Back to \(parent)"))
            .help(Text("Back to \(parent)"))

            VStack(alignment: .leading, spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    ForEach(Array(PathTrail.variants(segments).enumerated()), id: \.offset) { _, variant in
                        pathLine(variant, current: segments.count - 1)
                    }
                }
                if let count {
                    count
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func pathLine(_ variant: PathVariant, current: Int) -> some View {
        HStack(spacing: PanelMetrics.pathGap) {
            if !variant.hidden.isEmpty {
                HiddenLevels(levels: variant.hidden) { navigation.go(toDepth: $0, in: folder.id) }
                PathSeparator()
            }
            ForEach(variant.shown) { segment in
                if segment.depth != variant.shown.first?.depth { PathSeparator() }
                if segment.depth == current {
                    Text(segment.name)
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: PanelMetrics.pathCurrentMaxWidth, alignment: .leading)
                        .accessibilityLabel(Text("\(segment.name), current folder"))
                } else {
                    Button(segment.name) { navigation.go(toDepth: segment.depth, in: folder.id) }
                        .buttonStyle(.plain)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .accessibilityLabel(Text("\(segment.name), go to this folder"))
                }
            }
        }
        // Its natural width is what `ViewThatFits` compares with the room.
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct PathSeparator: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }
}

/// "…": the levels that did not fit, nearest first, ending with the listed folder. A native menu, so it also works
/// inside the panel (a second window would close it, decision 44).
private struct HiddenLevels: View {
    let levels: [PathSegment]
    let go: (Int) -> Void

    var body: some View {
        Menu {
            ForEach(levels) { level in
                Button {
                    go(level.depth)
                } label: {
                    Label(level.name, systemImage: "folder")
                }
            }
        } label: {
            Text("…")
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Hidden folders")
    }
}
