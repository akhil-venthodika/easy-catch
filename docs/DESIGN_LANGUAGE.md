# Easy Catch: design language

> Status: **draft** · 2026-11-24 · decisions 14–17 (see [README.md](README.md))
> **Agreed** = decided with Akhil. **Proposed** = a starting value to confirm on the reference screens (§9).
> Views take every value from these tokens. No hard-coded colours, fonts, sizes or radii.

Easy Catch should feel like part of macOS 26: Liquid Glass, system type and system colours. What makes it
Akhil's comes from a small set of accent colours, the icons, the motion and the copy, not from restyling the system.

---

## 1. Principles

1. **Native first.** Use the system component before drawing a custom one. Custom work goes where the app is unique: the file grid, the selection bar and the drag.
2. **Files are the content.** Chrome stays quiet so thumbnails carry the colour.
3. **Selection is never in doubt.** You can always tell what's selected, in which folders, and how many.
4. **Every state is designed**, including empty, missing folder, loading and no permission.

## 2. Appearance (agreed)

| Setting | Behaviour |
|---|---|
| **System** (default) | Follows macOS and switches live when macOS changes |
| **Light** / **Dark** | Fixed, whatever macOS is set to |

Set in Settings → Appearance. Applies to the panel and the Settings window.

## 3. Colour

### 3.1 Neutrals and text: system colours only (agreed)

Text, secondary text, separators, backgrounds and controls use macOS semantic colours (label, secondary label,
separator, control colours). They already adapt to light, dark, Increase Contrast and Reduce Transparency.
Errors use the system red. Warnings (a folder that can't be found) use the system orange, as on reference screen 5.

The Figma kit (macOS 26) has no window or content background colour, so three local tokens stand in for them.
The app uses the real system colours (`textBackgroundColor`, the last of `alternatingContentBackgroundColors`, `unemphasizedSelectedContentBackgroundColor`). Checked 2026-11-24: content and alternating rows match these values to within 1 (dark alternating is white at 4.7 % over the content colour); the selected well is `#DCDCDC` light and `#464646` dark, not `#3A3A3C` as drawn.

| Token | Light | Dark | Stands in for |
|---|---|---|---|
| `surface/content` | `#FFFFFF` | `#1E1E1E` | Text/content background under the files |
| `surface/alternating` | `#F4F5F5` | `#262626` | Alternating list rows |
| `surface/selected-well` | `#DCDCDE` | `#3A3A3C` | Grey well behind a selected thumbnail |

### 3.2 Accents (agreed, decision 14)

"Follow system" (default) uses the accent chosen in System Settings → Appearance. The curated set:

| Token | Classic Blue | Moss | Vermilion | Plum |
|---|---|---|---|---|
| `accent.fill` light | `#0F4C81` | `#3D6B2C` | `#B5391B` | `#6E3A8C` |
| `accent.fill` dark | `#3474BA` | `#4A8034` | `#C8431F` | `#9852BC` |
| `accent.onFill` | white | white | white | white |
| `accent.text` light | `#0F4C81` | `#3D6B2C` | `#B5391B` | `#6E3A8C` |
| `accent.text` dark | `#7EB0E6` | `#8DBE6E` | `#F08A6C` | `#C79BE0` |

- `accent.fill`: selected item background, focus ring, toggles, the selection bar's count badge.
- `accent.text`: accent-coloured text and small icons. In dark mode it's a lighter colour, because `accent.fill` dark only reaches about 3.4:1 against the panel.

**Contrast** (checked against stand-ins `#F2F2F4` light and `#1E1E20` dark):

| Pair | Minimum | Worst in set |
|---|---|---|
| `accent.onFill` on `accent.fill` | 4.5:1 | 4.74 (Moss, dark) |
| `accent.fill` against panel | 3:1 | 3.38 (Plum, dark; Vermilion 3.39) |
| `accent.text` against panel | 4.5:1 | 5.27 (Vermilion, light) |

The real panel is glass, so the backdrop varies. Re-check on screenshots of the built panel over a light and a
dark wallpaper before release.

### 3.3 Selection

| State | Look |
|---|---|
| Hover | Selection circle (`circle`) at the thumbnail's top-left (grid) or the row start (list); click it to add to the selection (decision 18) |
| Selected, panel active | Grid: grey well, `accent.fill` name pill, `checkmark.circle.fill`. List: `accent.fill` row, white text and check |
| Selected, panel not active | System's unemphasised (grey) selection, as Finder does. Built in piece 4 (decision 42); the accent is the one chosen in Settings → Appearance |
| Selected in another folder | Counted in the floating selection bar ("3 selected in 2 folders"). No counts in the sidebar |

## 4. Type (agreed, decision 16)

System font (SF Pro) through Apple's text styles. No custom fonts, no fixed point sizes.

| Use | Text style (proposed) | Colour |
|---|---|---|
| Folder name in the panel header | Headline | label |
| File name, grid | Callout, 2 lines max, middle-truncated | label |
| File name, list | Body, 1 line, middle-truncated | label |
| Item info (size, date) | Caption | secondary label |
| Selection bar | Callout | label |
| Settings | System defaults for forms | |

Middle truncation keeps file extensions visible (`Screenshot 2026…14.32.png`).

## 5. Spacing and size (proposed)

| Token | Value |
|---|---|
| `space.1` … `space.6` | 4 · 8 · 12 · 16 · 20 · 24 pt |
| Panel inner padding | `space.3` (12) |
| Grid gap | `space.2` (8) at default icon size, scaling with it |
| Icon size (grid) | 48–128 pt slider, default 64 (Finder-style, `INTERACTION.md`) |
| Panel size | 586 × 540 pt (decision 20): 168 pt sidebar + 418 pt file area; resizable later |
| Sidebar | Floating glass, inset 8 pt, corner radius 16 pt (concentric with the panel's 24) |

## 6. Shape and material

- **Panel: solid content area, glass controls** (agreed, decision 15, changed 2026-11-24). Files sit on the system window
  background; the folder switcher, view toggle, settings and selection bar float above it as Liquid Glass controls.
  How `MenuBarExtra`'s window style and SwiftUI's glass effect combine is checked in Phase 1.
- **Corner radii are concentric, not fixed** (proposed): the panel sets a container shape, and inner surfaces
  (grid tiles, selection bar, buttons) use `ConcentricRectangle` so their corners follow the panel's.
  Available from macOS 26 ([Apple docs](https://developer.apple.com/documentation/swiftui/concentricrectangle.md)).
- **Thumbnails** keep the file's own shape (a portrait photo stays portrait), centred in the tile, with a hairline
  separator-coloured border and a soft shadow (0 1 2, 18 % black, as in Figma), always. A border only when the image is
  lighter than the panel was the first idea; always is simpler and costs nothing in dark mode (decision 40).

## 7. Icons (agreed, decision 17)

| Icon | Spec | Now |
|---|---|---|
| **Menu bar** | The HIG: "Consider using a symbol to represent your menu bar extra", drawn in black and clear so the system can recolour it. The menu bar is 24 pt tall ([HIG](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar.md)) | **SF Symbol `folder`** (Akhil, 2026-11-24). Akhil may design a custom one later |
| **App icon** | Layered Liquid Glass icon made in [Icon Composer](https://developer.apple.com/icon-composer/). Layers drawn as SVG in a vector editor (Figma), grouped, with glass settings per group ([Apple docs](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer.md)) | A folder for now. Akhil designs the final one |
| **UI icons** | **SF Symbols only.** No hand-drawn icons, not even as stand-ins | |

### 7.1 SF Symbols rules ([HIG](https://developer.apple.com/design/human-interface-guidelines/sf-symbols.md))

- **Weight follows the text next to it.** Each of the nine symbol weights matches an SF Pro weight.
- **Outline in toolbars and lists; fill to show selection** with the accent: "The outline variant works well in toolbars, lists, and other places where you display a symbol alongside text."
- **Monochrome rendering** in system label colours, so symbols follow light, dark and vibrancy. Hierarchical only where a symbol has two layers worth separating.
- **Every symbol-only button has an accessibility label.**

### 7.2 Symbols in Figma

In Figma, a symbol is a character in the SF Pro font, at the kit's sizes: 13 pt Semibold in the menu bar, 13 pt Medium in buttons.
Character codes come from a name list checked against the kit's own glyphs (`wifi` U+100647 and `magnifyingglass` U+1002AB match).
That list is from 2020, so newer symbols are missing; copy those from the SF Symbols app (27.2 installed).

| Use | Symbol | Code |
|---|---|---|
| Menu bar icon, folder labels | `folder` | U+100215 |
| Settings | `gear` (shown as `gearshape` in the app) | U+10035F |
| Grid view | `square.grid.2x2` | U+1001F7 |
| List view | `list.bullet` | U+1002F2 |
| Sort menu | `chevron.down` | U+100188 |
| Clear selection | `xmark.circle.fill` | U+100061 |
| Selected (list) | `checkmark.circle.fill` | U+100063 |
| Not selected (list) | `circle` | U+100000 |
| Document / text / photo / audio / video / archive | `doc` · `doc.text` · `photo` · `music.note` · `film` · `archivebox` | U+100237 · U+10023F · U+1003C5 · U+10046A · U+1003B6 · U+10022D |

### 7.3 What the HIG says that affects this app (read 2026-11-24)

| Topic | HIG | What it means here |
|---|---|---|
| Menu or panel | "Display a menu — not a popover — when people click your menu bar extra … Unless the app functionality you want to expose is too complex for a menu" | A grid, multi-select and drag are too much for a menu, so a panel is justified. Write that down in `INTERACTION.md` |
| Glass | "Don't use Liquid Glass in the content layer." Regular glass suits "alerts, sidebars, or popovers" | Decision 15 changed: solid content area, glass only for controls |
| Text on materials | "use vibrant colors on top of it" | Labels and fills use the kit's vibrant colours, with Plus Darker (light) / Plus Lighter (dark) blending |
| Lists | Click a column heading to sort, again to reverse; alternating rows in multicolumn tables; a middle ellipsis for file names | List view gets sortable headers and middle truncation |
| Multi-item drag | Drag image after about 3 pt, translucent; "a small filled oval containing a number"; dropping into another app is always a copy | The drag shows a count badge. Copy is the only outcome, so no move/copy choice |
| Alternatives to drag | "Offer alternative ways to accomplish drag-and-drop actions" | Right-click and the selection bar need a non-drag action (to be decided in `INTERACTION.md`) |

Sources: [The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar.md) ·
[SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols.md) ·
[Materials](https://developer.apple.com/design/human-interface-guidelines/materials.md) ·
[Lists and tables](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables.md) ·
[Drag and drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop.md)

## 8. Component states (proposed)

| Component | States |
|---|---|
| **File item** | rest · hover · selected (active) · selected (inactive) · keyboard focus · **being dragged** (the whole tile or row at 50 % opacity, selection mark and name pill kept; only on files that are on screen; decision 47) · loading thumbnail · file vanished |
| **Sidebar folder row** (kit Item) | rest · current (kit Selected) · folder missing. No counts |
| **Toolbar glass controls** | Sort pop-up and grid/list toggle at the kit's 36 pt size, so they line up |
| **Sidebar actions** | + Add Folder… · Settings, below a separator at the sidebar's foot |
| **Selection bar** | hidden (nothing selected) · "1 selected" · "N selected in M folders" with Clear |
| **Panel** | normal · empty folder · no folders yet (first run) · no permission · loading |
| **Settings** | System form controls; their own states |

Motion for these states lives in `MOTION.md`, sounds in `SOUND.md`, words in `VOICE.md`.

## 9. Reference screens

Figma file: Iterations & Ideas (the maintainer's Figma file, not public), built on Apple's
**macOS 26** kit (added to the file; Apple's terms accepted). Local components: File Tile, File Row, Selection Mark, List Icon, thumbnails.

| # | Screen | Status |
|---|---|---|
| 1 | Panel, grid, light and dark | v3 (sidebar). Built in pieces 2b and 3a (2026-11-24) |
| 2 | Panel, list, light and dark | v3 (sidebar). Built in piece 2b (2026-11-24) |
| 3 | Selection across two folders, with the selection bar | Covered by 1–2 (2 in Downloads + 1 in Desktop, "3 selected in 2 folders") |
| 4 | First run (no folders yet), light and dark | v2: Downloads and Desktop suggested and ticked (decision 21). Agreed |
| 5 | Folder missing, light and dark | v1. Agreed |
| 6 | Settings window: View and Appearance tabs, light and dark | v1. Agreed. Tabs: General · Folders · View · Appearance · Sound. **View built 2026-11-25 without Icon size, Show item info and List columns** (Later, decision 49). **Appearance built 2026-11-26** (Mode and the accent swatches; `accent.text` isn't used yet, so it isn't in the code) |
| 7 | Preview card over the panel, light and dark (Figma `58:1822`, `58:2155`) | **Agreed 2026-11-24.** Card 562 × 516 at 12 pt, solid `surface/content`, hairline and the panel's shadow; scrim 28 % black (light) or 50 % (dark); header with name, kind · size · date and kit glass buttons Open, Share…, ✕; Quick Look view in the body with 8 pt corners; pager ‹ 2 of 3 › as glass buttons in a strip of its own under the Quick Look view (which ends 44 pt higher) when several files are selected, so it never covers video or PDF controls (moved 2026-11-24 after Akhil's test) |
| 8 | Open many files, light and dark (Figma `59:2344`, `59:2450`) | **Agreed 2026-11-24.** Card 300 pt wide, 14 pt corners, centred over the same scrim: title (15 pt bold), one line of body, kit Push Buttons Cancel and the default Open 25 Files. The selection bar underneath reads "25 selected" |

| 9 | Drag, light and dark (Figma `67:2818`, `67:3022`) | **Agreed 2026-11-24** (decision 47). The grid panel while two selected files (and a third, in another folder, off screen) are dragged: the two dragged tiles on screen at 50 %, the fanned stack of 3 with the system count badge and the pointer over the wallpaper beside the panel. The selection bar is unchanged |
| 10 | Drag · Stack spec (Figma `70:3314`) | **Agreed 2026-11-24.** The stack at 3× with its angles and offsets; 1, 2, 3, 4 and 7 files; the gathering at 0, 60, 120 and 250 ms (the 60 and 120 ms frames computed from the ease-out curve, not measured); Reduce Motion; the dragged look of a tile and of a list row. The count badge is drawn as the system's, from memory: its real look and position are to be checked in the running app |
| 11 | Settings · Folders, light and dark (Figma `75:3528`, `75:3689`) | **Agreed 2026-11-24** (decision 48). The Settings window of screen 6 with the Folders tab selected: five sample rows (one selected, one renamed, one missing) and **Add Folder…** and **Remove** under the list |
| 12 | Settings · Folders · States (Figma `78:3761`) | **Agreed 2026-11-24.** Nothing selected (Remove off), renaming in place, empty list, right-click menu. Light only |

### 9.1 Working with the kit in Figma

- Kit controls fake light-mode vibrancy with a **Linear Burn** layer blend, and some (Section Header) use unbound black text.
  The kit has no dark version of this. On dark screens, set those blends to Normal and bind text to the kit's Labels colours.
- Glass controls (Window/Button, Window/Segmented Control, Window/Pop-Up Button) have a nested Liquid Glass instance with a
  `Mode` property; set it to Dark on dark screens.
- SF Symbols go in as SF Pro text using the codes in §7.2.
- Kit controls are tinted with the system blue (`Controls/Tint`, `Accents/Blue`). Rebind those fills to `accent/fill`
  (switches, segmented controls, Default push buttons, the current sidebar item's symbol).
- Known kit gap: in dark mode the off-switch track and the slider's empty track stay faint. The real app uses the system controls.
