# Easy Catch: architecture

> Status: **agreed direction, not built** · 2026-11-24 · the numbered decisions it cites: (see [README.md](README.md))
> API names below are the intended ones. Anything marked *spike* is checked in Phase 1 before it's relied on.

One macOS app, SwiftUI with AppKit where SwiftUI falls short. macOS 26 and newer. No third-party
dependencies in the MVP. No network access.

---

## 1. Shape of the app

| Piece | How |
|---|---|
| Menu bar icon + panel | SwiftUI `MenuBarExtra` with the window style, so the panel can hold a grid, not just a menu |
| No Dock icon | The app runs as an agent app (`LSUIElement`) |
| Settings window | SwiftUI `Settings` scene, opened by ⌘, or the gear. *Spike 2:* the Tahoe workaround (hidden window) |
| Launch at login | `SMAppService` |
| Right-click menu on the icon | **MenuBar** (decision 53, spike 9): an `NSEvent` local monitor sees a right-click (or Control-click) on the icon's own `NSStatusBarWindow`, shows a native `NSMenu` (Settings…, Quit) and swallows the click, so the panel doesn't open. `MenuBarExtra` has no hook for this, so it relies on undocumented behaviour (re-checked on each macOS update). Settings… calls a SwiftUI `openSettings` captured by a view in a hidden, never-shown window created at launch (the AppKit `showSettingsWindow:` route is refused by SwiftUI) |

## 2. Layers

Reading files and acting on files are kept apart (decision 11). Anything that changes the disk goes
through one layer, with a preview and Undo.

```
            ┌──────────────── UI (SwiftUI) ────────────────┐
            │  Panel · Grid/List · Selection bar · Settings │
            └──────┬───────────────┬───────────────┬────────┘
                   │ reads         │ selects/drags │ asks to act
            ┌──────▼──────┐  ┌─────▼──────┐  ┌─────▼────────────┐
            │  Catalog    │  │ Selection  │  │ Actions          │
            │  (reading)  │  │ (logic)    │  │ open, reveal     │
            │  list, sort │  │ Finder     │  │ later: move,     │
            │  metadata   │  │ rules,     │  │ rename, trash    │
            │  watch      │  │ cross-     │  │ preview + Undo   │
            └──────┬──────┘  │ folder     │  └─────▲────────────┘
                   │         └────────────┘        │ a plan (data)
            ┌──────▼──────┐                 ┌──────┴───────────┐
            │  Folders    │                 │ Intelligence     │
            │  bookmarks  │                 │ (later)          │
            │  (read-     │                 │ reads Catalog,   │
            │   write)    │                 │ proposes groups  │
            └─────────────┘                 └──────────────────┘
```

| Layer | Job | Notes |
|---|---|---|
| **Folders** | The user's folder list and access to it | Picked with an open panel, stored as **read-write security-scoped bookmarks**. Handles stale bookmarks and folders that were moved or deleted (error state). *Spike 6* |
| **Catalog** | Lists a folder's files and subfolders with the metadata the UI and later AI need: name, kind, type (`UTType`), size, date added, date modified | Sorting and date groups live here (decisions 19, 38). Skips hidden files and partial downloads (decision 30). Watches each folder with a dispatch source, throttled to one report per 150 ms, and rescans when the panel opens (decision 29). Lists any folder location, not only sidebar folders. Listing runs off the main thread, and an older answer never overwrites a newer one. Read-only, never touches the disk |
| **Thumbnails** | Real previews | `QLThumbnailGenerator` (real previews only, decision 40), cached in memory keyed by file + modified date + size + pixel size; "no preview" is cached too. Only visible tiles and rows ask; the macOS icon shows until the preview arrives |
| **Selection** | Which files are selected, across folders, in order | Pure logic with no UI, so it can be unit-tested: click, ⌘-click, ⇧-click ranges, ⌘A, arrows, Esc. The cross-folder rule lives here. Files stay selected at any depth inside a listed folder (`keepOnly`, decision 54); `SelectionPlaces` groups the selection by folder for the list in the bar; `FolderOpening` says when Return or ⌘↓ may go into a folder; the selection before a folder click is remembered so a double-click into the folder can give it back |
| **Navigation** | Where the user is inside each listed folder: the folders opened one inside the other | Decision 54. `NavigationTrails` (pure, unit-tested: enter, up, go to a level, jump to a folder, fall back to the nearest folder that still exists), wrapped by the observable `FolderNavigation`. Kept in memory per listed folder, never saved. `PathTrail` makes the header's path variants (longest first); the view picks the first that fits. `FolderPath` is the shared, pure path logic. `WatchedFolders` says what the Catalog watches: the listed folders, the folder shown, and the folder of every selected file |
| **Drag** | Turns the selection into one drag | Files as URLs (spikes 1 and 3, decision 26). Piece 4a (built): SwiftUI `dragContainer` + `dragContainerSelection` over the file area. Piece 4b (decision 47, designed): the drag is started in AppKit (`beginDraggingSession`, one dragging item per file) so the gathering stack can show files that aren't on screen. `DragTracker` (pure logic, unit-tested) turns drag phases into one "started" and one "ended (dropped or not)" per drag for the sounds (decisions 31, 46); it is fed from AppKit's source callbacks once 4b lands |
| **Quick Look** | Space to preview | AppKit `QLPreviewView` inside a card over the fixed-size panel, so no second window can close the menu bar panel; follows the selection, pager for several files (decision 44) |
| **Actions** | The only layer allowed to act on files | MVP: open (`NSWorkspace`, with a confirmation above 20 files), Show in Finder, Copy to the clipboard. Later: move, rename, trash, each with a preview first and Undo (`UndoManager`) |
| **Preferences** | View options, appearance, accent, sound toggle | `UserDefaults` (`@AppStorage`). Appearance sets the app's colour scheme; accent sets the tint |
| **Sound** | Plays the one sound (drop) | Silent unless the toggle is on. Plays through `AudioServicesPlaySystemSound`, so macOS also mutes it when "Play user interface sound effects" is off (decision 33, spike 4) |
| **Intelligence** *(later)* | Suggests how to group files into folders | Reads from Catalog, returns a **plan as data** (folder names + files) and never moves anything itself. Actions shows the plan and carries it out with Undo. On-device first (Foundation Models); hidden on Macs that can't run it |

## 3. Storage

| What | Where |
|---|---|
| Folder bookmarks + order + labels | `folders.json` in the container's `Application Support/com.akhilv.EasyCatch/` (decision 35). An unreadable file is kept aside as `folders.unreadable.json`, never overwritten |
| Preferences | `UserDefaults` |
| Thumbnails | Memory only, rebuilt on launch |

Nothing else is stored. No accounts, no analytics.

## 4. Permissions and privacy

- **App Sandbox on** (decision 13), so the Mac App Store stays possible.
- **File access** (decision 28, checked in spike 6): folders the user picks, read-write, kept as security-scoped bookmarks;
  plus the Downloads folder through its own entitlement (macOS asks once). Entitlements in the built app:
  `com.apple.security.app-sandbox`, `com.apple.security.files.user-selected.read-write`,
  `com.apple.security.files.downloads.read-write`. The `bookmarks.app-scope` entitlement turned out not to be needed.
- **No network entitlement** in the MVP. The website can truthfully say Easy Catch never goes online.
  A cloud AI add-on would change this and gets its own privacy note.

## 5. Project layout (Phase 0, created 2026-11-24 with Xcode 27.2)

```
tools/easy-catch/
  README.md · LICENSE · .gitignore
  docs/                     the brief, architecture and design docs
  design/icon/              the app icon's layers
  EasyCatch/                Xcode's project folder
    EasyCatch.xcodeproj/    project.xcproj: Xcode 27's readable (JSON-like) project file; folders are synced, so adding files doesn't edit it
    EasyCatch/              app sources, grouped by layer: Design/ (tokens), Folders/, Catalog/, Thumbnails/, Selection/, Actions/ (open, reveal, copy, Quick Look), Panel/, MenuBar/ (the icon's right-click menu and the hidden Settings opener)
    EasyCatchTests/         Swift Testing: selection rules, sorting, bookmark handling
    EasyCatchUITests/       empty for now; can automate the done criteria later (runs on the Mac, no simulator)
```

Settings: Swift 6 language mode, main-actor default isolation, deployment target macOS 26.0, App Sandbox with user-selected
read-write files and read-write Downloads access, `LSUIElement` (no Dock icon), app ID `com.akhilv.EasyCatch`, no network entitlement.
No `package.json`, so `scripts/build-tools.mjs` and the Cloudflare build skip this folder.

## 6. Testing

- **Unit tests** (Swift Testing) for logic only: selection rules, sorting, bookmark recovery, sound gating.
- **A manual checklist**: the done criteria, light / dark, VoiceOver, keyboard only,
  Reduce Motion, Reduce Transparency, drag into Finder / Mail / Slack.
- No unit tests for views.
