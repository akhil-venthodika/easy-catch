//
//  Tokens.swift
//  EasyCatch
//
//  Design tokens from docs/DESIGN_LANGUAGE.md. Views take every size, radius and surface colour from here.
//  Text and symbol colours are system semantic colours and are used directly (`.primary`, `.secondary`).
//

import AppKit
import SwiftUI

/// Spacing scale (DESIGN_LANGUAGE §5): 4 · 8 · 12 · 16 · 20 · 24 pt.
enum Space {
    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s5: CGFloat = 20
    static let s6: CGFloat = 24
}

/// Corner radii (DESIGN_LANGUAGE §5–6). The panel's own corners come from the system window.
enum Radius {
    /// Floating glass sidebar, concentric with the panel's 24 pt corners.
    static let sidebar: CGFloat = 16
    /// Grouped boxes inside the file area (first-run suggestions).
    static let group: CGFloat = 10
    /// Hover highlight behind a sidebar action.
    static let item: CGFloat = 6
    /// The grey well behind a selected tile (Figma `radius/tile`).
    static let tile: CGFloat = 8
    /// The accent pill behind a selected tile's name (Figma `radius/pill`).
    static let pill: CGFloat = 5
    /// A thumbnail in the grid, and the small photo that stands for an image in the list (Figma Thumb and List Icon).
    static let thumbnail: CGFloat = 3
    static let listThumbnail: CGFloat = 2
}

/// Fixed geometry of the panel (decision 20, Figma reference screens 1–5).
enum PanelMetrics {
    static let width: CGFloat = 586
    static let height: CGFloat = 540
    /// The glass sidebar itself; it sits `sidebarInset` from the panel's leading, top and bottom edges.
    static let sidebarWidth: CGFloat = 160
    static let sidebarInset: CGFloat = 8
    static let sidebarActionHeight: CGFloat = 28
    /// Title row at the top of the file area.
    static let headerTop: CGFloat = 10
    static let headerHeight: CGFloat = 36
    static let headerLeading: CGFloat = 14
    static let headerTrailing: CGFloat = 10
    /// The path in the header (Figma "Subfolders"): the current folder is cut at its end beyond this width, and the
    /// path items sit this far apart.
    static let pathCurrentMaxWidth: CGFloat = 110
    static let pathGap: CGFloat = 3
    /// Empty states (first run, folder missing): large symbol, centred a little above the middle.
    static let emptyStateSymbolSize: CGFloat = 40
    static let emptyStateBottomInset: CGFloat = 56
    static let suggestionsWidth: CGFloat = 280
    static let emptyStateTextWidth: CGFloat = 260
    static let hairline: CGFloat = 0.5
    /// The solid file area: everything right of the sidebar.
    static var fileAreaWidth: CGFloat { width - sidebarInset - sidebarWidth }
    /// The floating selection bar (Figma): 40 pt tall, 10 pt above the panel's bottom edge.
    static let selectionBarHeight: CGFloat = 40
    static let selectionBarBottom: CGFloat = 10
    /// Room kept free at the bottom of the files while the bar shows, so the last row can still be reached.
    static var selectionBarClearance: CGFloat { selectionBarHeight + selectionBarBottom + Space.s2 }

    /// Inside the selection bar: the check and its count start 14 pt in; the buttons sit 2 pt from the end.
    static let selectionBarLeading: CGFloat = 14
    static let selectionBarTrailing: CGFloat = 2
    /// The gap between the bar's check and its count.
    static let selectionBarIconGap: CGFloat = 6

    /// The list of folders that hold selected files, above the bar (Figma "Selection list").
    static let selectionListWidth: CGFloat = 268
    static let selectionListRow: CGFloat = 46
    static let selectionListPadding: CGFloat = 6
    static let selectionListGap: CGFloat = 6
    /// Between a row's name and its path.
    static let selectionListTextGap: CGFloat = 1
    static let selectionListMaxRows = 5

    /// The "Couldn't open" notice floats under the header, built like the selection bar.
    static let noticeHeight = selectionBarHeight
    static var noticeTop: CGFloat { headerTop + headerHeight + Space.s2 }
    static let noticeLeading = selectionBarLeading
    static let noticeTrailing = selectionBarTrailing
    /// Smallest gap between the panel and the screen's edges (the system would put it flush against them).
    static let screenEdgeMargin: CGFloat = 12
}

/// The preview card over the files (decision 44, Figma reference screen 7): 562 × 516, inset 12 pt from the panel,
/// with 12 pt corners that are concentric with the panel's 24 pt ones. The panel itself never changes size.
enum PreviewMetrics {
    /// The gap between the file's name and the line under it in the header.
    static let titleLineGap: CGFloat = 1
    static let inset: CGFloat = 12
    static let cornerRadius: CGFloat = 12
    static let headerLeading: CGFloat = 16
    static let headerTrailing: CGFloat = 10
    static let headerTop: CGFloat = 10
    static let headerBottom: CGFloat = 8
    /// The Quick Look view: 4 pt under the header, 12 pt from the other three edges, 8 pt corners.
    static let bodyTop: CGFloat = 4
    static let bodyInset: CGFloat = 12
    static let bodyRadius: CGFloat = 8
    /// The pager has its own strip under the preview: this far below the preview and above the card's bottom edge.
    static let pagerTop: CGFloat = 8
    static let pagerBottom: CGFloat = 12
    /// Gap between the glass buttons.
    static let buttonGap: CGFloat = 4
    /// Soft shadow: a hairline halo and a long drop (Figma: 0 0 1 at 12 %, 0 12 32 at 22 %).
    static let haloOpacity = 0.12
    static let haloRadius: CGFloat = 1
    static let dropOpacity = 0.22
    static let dropRadius: CGFloat = 16
    static let dropOffset: CGFloat = 12
}

/// The "Open 25 files?" card (Figma reference screen 8).
enum ConfirmationMetrics {
    static let width: CGFloat = 300
    static let cornerRadius: CGFloat = 14
    static let paddingTop: CGFloat = 20
    static let paddingSide: CGFloat = 20
    static let paddingBottom: CGFloat = 16
    static let textGap: CGFloat = 8
    static let buttonGap: CGFloat = 8
    static let haloRadius: CGFloat = 0.5
    static let dropOpacity = 0.22
    static let dropRadius: CGFloat = 8
    static let dropOffset: CGFloat = 12
}

/// The Settings window (Figma reference screens 6 and 11, decision 48). Sizes are the content under the tab bar;
/// the system adds the title bar and the tabs (about 99 pt in Figma). The window's height follows the tab.
enum SettingsMetrics {
    static let width: CGFloat = 560
    /// Folders: 462 pt window in Figma minus the title bar and tabs.
    static let foldersHeight: CGFloat = 363

    // Folders tab (Figma 75:3528 and 78:3761)
    static let contentTop: CGFloat = 18
    static let contentSide: CGFloat = 24
    static let contentBottom: CGFloat = 24
    /// Between the intro line and the box.
    static let introGap: CGFloat = 12
    static let rowGap: CGFloat = 10
    static let rowVertical: CGFloat = 8
    static let symbolWidth: CGFloat = 22
    /// Between a row's name and its path.
    static let lineGap: CGFloat = 1
    static let renameFieldWidth: CGFloat = 240
    /// The path line on a selected (accent) row.
    static let selectedDetailOpacity = 0.75
    static let emptySymbolSize: CGFloat = 28
    static let emptyGap: CGFloat = 6
    static let emptyButtonTop: CGFloat = 18

    // Appearance tab (Figma 38:3535)
    /// The Light / Dark / System control.
    static let modePickerWidth: CGFloat = 210
    /// An accent swatch: the dot, and the ring around the chosen one.
    static let swatchDot: CGFloat = 16
    static let swatchSize: CGFloat = 24
    static let swatchRing: CGFloat = 1.5
    static let swatchGap: CGFloat = 10
}

/// The dim layer under a card that sits over the files (Figma: 28 % black in light, 50 % in dark).
enum Scrim {
    static func opacity(for scheme: ColorScheme) -> Double { scheme == .dark ? 0.5 : 0.28 }
}

/// Grid tiles (Figma File Tile).
enum TileMetrics {
    static let width: CGFloat = 96
    static let well: CGFloat = 76
    static let picture: CGFloat = 60
    static let nameWidth: CGFloat = 86
    static let gap: CGFloat = 2
    /// The selection circle's inset from the well's corner.
    static let markInset: CGFloat = 3
    /// Room around a selected tile's name pill, and above and below the whole tile.
    static let namePillHorizontal: CGFloat = 5
    static let namePillVertical: CGFloat = 1
    static let verticalPadding: CGFloat = 2
    /// Tiles per row: what fits in the file area with its 8 pt side padding. The keyboard needs to know it too.
    static var columns: Int {
        Int((PanelMetrics.fileAreaWidth - 2 * Space.s2 + gap) / (width + gap))
    }
}

/// The selection circle (hover circle) at a tile's corner or a row's start.
enum SelectionMarkMetrics {
    /// The space it takes, and the circle and its symbol inside it.
    static let slot: CGFloat = 18
    static let diameter: CGFloat = 15
    static let symbolSize: CGFloat = 15
    /// The white disc behind an empty circle, so it shows over a photo.
    static let backingOpacity = 0.9
    /// The empty circle is a little smaller than the checked one.
    static let restingScale = 0.8
    static let shadowOpacity = 0.25
    static let shadowRadius: CGFloat = 0.75
    static let shadowOffset: CGFloat = 0.5
}

/// The soft shadow under a thumbnail in the grid (Figma: 0 1 2, 18 % black).
enum ThumbnailShadow {
    static let opacity = 0.18
    static let radius: CGFloat = 1
    static let offset: CGFloat = 1
}

/// Surfaces (DESIGN_LANGUAGE §3.1). The Figma tokens stood in for these system colours.
enum Surface {
    /// `surface/content`: solid background under the files (decision 15).
    static let content = Color(nsColor: .textBackgroundColor)
    /// `surface/alternating`: alternating list rows, grouped boxes.
    static let alternating = Color(nsColor: NSColor.alternatingContentBackgroundColors.last ?? .controlBackgroundColor)
    /// Hairline borders around grouped boxes.
    static let separator = Color(nsColor: .separatorColor)
}

/// The ring that shows where keyboard focus is in the files: the system's own focus colour, so it follows Increase
/// Contrast and the accent like the rings of system controls.
enum FocusRing {
    static let color = Color(nsColor: .keyboardFocusIndicatorColor)
    static let width: CGFloat = 2
}

/// What sits on the accent (DESIGN_LANGUAGE §3.2: white on every accent). The accent itself is `AccentChoice`, read
/// from the environment (`\.accent`) so a change in Settings shows at once.
enum AccentStyle {
    static let onFill = Color.white
}

/// Selected things change look when the panel's window is not the active one: grey, as in Finder (DESIGN_LANGUAGE §3.3).
struct SelectionColors {
    let isActive: Bool
    let accent: AccentChoice

    var fill: Color { isActive ? accent.fill : Color(nsColor: .unemphasizedSelectedContentBackgroundColor) }
    var text: Color { isActive ? AccentStyle.onFill : .primary }
    /// The grey well behind a selected tile's picture.
    static let well = Color(nsColor: .unemphasizedSelectedContentBackgroundColor)
}

/// Motion tokens (MOTION.md §1). Reduce Motion turns movement into a fade; the views check it.
enum Motion {
    /// Going into a folder, back out, or to a level of the path is a switch, not a transition (Akhil's hand test,
    /// 2026-12-02): the folder's files replace the old ones at once, and the selection bar and the file area do not
    /// animate for the moment the selection changes.
    static func instantly(_ change: () -> Void) {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction, change)
    }

    static let quick = Animation.easeOut(duration: 0.12)
    static let standard = Animation.snappy
    static let gentle = Animation.smooth
}

/// Status colours. Warnings (a folder that can't be found) use the system orange, as on reference screen 5.
enum StatusColor {
    static let warning = Color.orange
    static let error = Color.red
}
