# Easy Catch: brief

> Status: **agreed** · 2026-11-24 · architecture: [ARCHITECTURE.md](ARCHITECTURE.md)
> Working name. A full name check (App Store, web, domain, trademark) happens before the public release.

A macOS menu bar app that shows the folders you pick in one panel, with real previews, and lets you
select files from any of them and drag them all out in one go.

---

## Who it's for

Mac users who live in a few folders (Downloads, Desktop, a project folder) and keep pulling files out of
them into other apps: Finder, Mail, Slack, Figma, a browser upload field.

## The problem

A Dock stack shows one folder, and you can open or drag **one file at a time**. Getting three files from
Downloads and one from Desktop into an email means opening Finder windows and juggling them.

## What sets it apart

**Collecting files across folders.** Pick two files in Downloads, switch to Desktop, pick one more, then drag
all three out in a single drag. The selection stays while you move between folders.

Existing apps checked on 2026-11-24:

| App | Folders in menu bar | Multi-file drag | Previews | Price · min macOS |
|---|---|---|---|---|
| [Folder Peek](https://sindresorhus.com/folder-peek) | Several, as menus | Not stated (single-file drag) | "File preview" | $6 · 26.4 |
| [FilePop](https://apps.apple.com/app/id6767933791) | One folder at a time, favourites sidebar | Yes, in "mini mode" | Thumbnails + Quick Look | $9.99 · 13.0 |

FilePop covers most of the single-folder job. Easy Catch's reason to exist is gathering across folders.
QuickFiles and Folder Shelf were not checked (their pages returned 404).

## In the MVP

- Menu bar icon that opens a panel. No Dock icon.
- First run suggests Downloads and Desktop (both ticked, one Add button) plus Choose Another Folder…
- Add, remove and reorder folders in Settings. Picks survive a restart.
- Panel: a folder sidebar, **+ Add Folder** and **Settings** at its foot; grid / list toggle (one choice for every folder) and sort in one toolbar row.
- Date groups when sorted by date: Today · Yesterday · Previous 7 Days · Earlier (toggle in Settings → View, on by default).
- A selection circle appears on hover; clicking it selects without a modifier key.
- Live updates: a file that lands in a folder appears while the panel is open.
- Real thumbnails; Space opens Quick Look.
- Finder selection rules: click, ⌘-click, ⇧-click, ⌘A, arrow keys, Esc clears.
- Selection carries across folders; a bar shows the count and a Clear action.
- Drag several files out to any app.
- Without dragging: Copy (⌘C) and Share… for the selection, in the right-click menu and the selection bar.
- Double-click opens a file. Right-click: Open, Show in Finder, Quick Look.
- Right-click the menu bar icon: a small menu with Settings… and Quit Easy Catch (added 2026-12-01, decision 53).
- Go into folders inside the panel: double-click, Return or ⌘↓ in; a Back button, ⌘↑ and a path out. The selection and the count carry across levels, and the count opens a list of where the selected files are (added 2026-12-01, decision 54).
- Settings window (⌘, or the gear in the panel):
  - **General**: launch at login, Quit Easy Catch (also ⌘Q in the panel)
  - **Folders**: add, remove, reorder, label
  - **View**: show previews, sort by, group by date (icon size, show item info and list columns moved to Later, 2026-11-25)
  - **Appearance**: Light / Dark / System, accent colour ("Follow system" by default)
  - **Sound**: one toggle, off by default
- One sound, at the drop. Picking files up is silent, and so is a folder that goes missing (decision 50).
- Keyboard, VoiceOver, Reduce Motion and Reduce Transparency all work.

## Not in the MVP

- File management (rename, move, trash). AI grouping will need moves later, so the architecture plans for it.
- Search across the whole disk, cloud folders, sync.
- Browsing above a listed folder: the app cannot read it (spike 10).
- Windows or other platforms.

## Later

Settings → View: icon size, show item info, list columns (designed in Figma screen 6; decision 39's single date column stands until then) · Global shortcut · search inside a folder · per-folder view · group by kind or folder, text size, grid spacing, label position,
relative dates · sizes for packages in the list (apps and Keynote or Pages packages show "--" now) · dropping files into a folder · file actions (rename, trash, move) · panel centred under its menu bar icon (needs our own menu bar item, O8) · named themes (each with light
and dark) · a custom sound set · Dock entry point · macOS older than 26 · signing and notarisation (decided before the public release) ·
auto-updates · the second iteration of the folder header and the selection list (hover and keyboard states of the path items, shorter paths in the list's rows, an enter button on folder tiles) · **AI grouping into folders** (on-device first, planned separately).

## Done means

Each line can be checked on a real Mac running macOS 26.

1. Add 3 folders; quit and relaunch: all 3 are still there, in the same order, without asking for access again.
2. Each folder shows its files with real thumbnails (images, PDFs, videos), not just generic icons.
3. Select a file and press Space: Quick Look opens it. Space again closes it.
4. Click, ⌘-click, ⇧-click, ⌘A, arrow keys and Esc behave as they do in Finder.
5. Select 2 files in one folder and 1 in another, then drag once into Finder, Mail and Slack: all 3 arrive each time.
6. A file saved into a watched folder appears in the open panel within 2 seconds, without reopening it.
7. Light, Dark and System modes all work; System follows a macOS appearance change while the app is running.
8. Every accent colour passes WCAG AA contrast in light and dark.
9. The whole panel works with the keyboard alone, VoiceOver reads every item and action, and Reduce Motion and
   Reduce Transparency change the app's motion and materials.
10. Sounds are off on first launch, and turning them on plays the drop sound.
11. The app makes no network requests (it has no network entitlement).
