# Easy Catch: interaction

> Status: **agreed** · 2026-11-24 · decisions (see [README.md](README.md)) · look in [DESIGN_LANGUAGE.md](DESIGN_LANGUAGE.md)
> **Agreed** = decided with Akhil. **Proposed** = follows Finder or the HIG; confirm or change. **Open** = needs Akhil's call.
> Anything about how macOS behaves that hasn't been tested yet is marked *spike*.

The rule of thumb: **behave like Finder** wherever Finder already has an answer, and add only what the app's purpose needs
(selection across folders, the hover circle, the selection bar).

---

## 1. Why a panel, not a menu (agreed)

The HIG says to show a menu when people click a menu bar extra, "unless the app functionality you want to expose is too complex
for a menu". Easy Catch shows thumbnails, a grid and a list, multi-selection across folders and drag and drop. None of that fits
in a menu, so it opens a panel.

## 2. Opening and closing the panel (agreed)

| Action | Result |
|---|---|
| Click the menu bar icon | Opens the panel; click again to close |
| Click outside the panel | Closes it (*spike*: confirm `MenuBarExtra` window behaviour on macOS 26) |
| Esc | First press clears the selection; with nothing selected, closes the panel |
| Open a file (double-click, ⌘O) | The file opens in its app; the panel closes because that app comes to the front |
| Open Settings (⌘, or the gear) | Settings opens in front and the panel closes, so Settings isn't hidden behind it. The selection is kept (added 2026-11-25 after Akhil's hand test; checked by Akhil the same day) |
| During a drag | The panel stays open until the drop finishes, even when the pointer leaves it |

The panel reopens on the folder and view you last used. The selection is kept while the app runs (§4).

## 3. Selecting (agreed: decision 18 and Finder rules)

| Input | Result |
|---|---|
| Click | Selects that file only (clears other selections, in every folder) |
| ⌘-click | Adds or removes that file |
| ⇧-click | Selects the range from the last clicked file, within the same folder |
| Hover circle (`circle`) | Click it to add or remove the file without a modifier key. Selected files keep a filled `checkmark.circle.fill` |
| ⌘A | Selects every file in the current folder (adds to selections in other folders) |
| Click empty space | Clears the selection in the current folder only |
| Clear (selection bar) | Clears the selection in every folder |

**Across folders:** switching folders in the sidebar keeps the selection. The selection bar counts everything: "3 selected in 2 folders".
Plain click clears everything everywhere, as in Finder, which is why the hover circle and ⌘-click both add rather than replace.

Details settled while building (decision 42):
- A ⇧-click again shrinks the range back toward the anchor, or swings it past, instead of only growing it. Files picked earlier with ⌘-click stay.
- A range stays inside one folder. With no anchor in the folder a ⇧-click is a plain click.
- Files that were deleted or moved away, or whose folder left the sidebar, leave the selection by themselves.

## 4. Keyboard (agreed)

| Keys | Action | Source |
|---|---|---|
| ← → ↑ ↓ | Move the focus | Finder |
| ⇧ + arrows | Extend the selection | Finder |
| Space | Quick Look the selected files (arrows step through them) | Finder |
| ⌘O | Open the selected files | Finder |
| ⌘1 · ⌘2 | Grid · List | Finder uses ⌘1 icons, ⌘2 list |
| ⌘A | Select all in this folder | Finder |
| ⌘C | Copy the selected files (§7) | Standard |
| Typing | Jump to the first file starting with those letters | Finder |
| Tab | Move between the sidebar and the files | Standard |
| ⌘, | Settings | Standard |
| Esc | Clear the selection, then close (§2) | Easy Catch |

How the arrow keys move (decision 42):
- **Grid:** left and right step through the files in order and wrap to the next row. Up and down keep the column; if the row above or below is shorter they take its last tile. Rows restart in every date group, so up and down cross from one group to the next.
- **List:** up and down move one row; left and right do nothing.
- Nothing selected: down and right start at the first file, up and left at the last. At the first or last file nothing moves.
- The files hold keyboard focus when the panel opens and after a click, so the arrows move between files, not between sidebar rows. Tab moves between the sidebar and the files.
- Typing letters selects the first file whose name starts with them; letters typed within one second of each other are joined, so "ap" finds "apple".

## 5. Dragging (agreed in principle: HIG)

| Case | Result |
|---|---|
| Drag a selected file | Drags **every** selected file, across all folders |
| Drag a file that isn't selected | Drags only that file and makes it the selection (Finder does the same) |
| Drag image | Starts after about 3 pt of movement; a fanned stack of up to 4 of the files' thumbnails, the grabbed file in front (decision 47; the stack's translucency is **unverified**, macOS draws drag images) |
| Count badge | "A small filled oval containing a number" when more than one file is dragged (HIG). macOS draws it, with the full count even when only 4 thumbnails are shown |
| The files in the panel | The dragged files that are on screen fade to 50 % until the drag ends (decision 47) |
| Drop into another app or Finder | Always a **copy**: the originals stay where they are (HIG: drag between apps "always results in a copy") |
| After the drop | Selection is kept, so the same files can go to a second place |
| Sound | "Drop" sound if sounds are on and the drop can be detected (*spike 3*) |

## 6. Previewing and opening (agreed)

- **Space** opens Quick Look for the selection; Space or Esc closes it.
- **Double-click** opens the file in its default app.
- **Right-click** shows a menu: Open · Quick Look · Show in Finder · Copy · Share…

Details settled while building (decisions 43, 44, 45):
- **Quick Look is a card inside the panel** (reference screen 7), not a separate window: a click in any other window closes the menu bar panel. Space opens it on the selection and closes it again; Esc closes it first (then clears the selection, then closes the panel); so does the round close button. Space closes it too, even after a click in a video or PDF (as in Finder): to pause a video, click it. It follows the selection.
- **Arrow keys with the card open:** one file selected, they move to the next or previous file in the folder and the preview follows; several selected, they step through the selected files and the pager shows where you are ("2 of 3"). The pager's buttons do the same.
- The card's **Open** and **Share…** act on the file shown.
- **Open** with double-click or ⌘O opens every selected file in its default app; folders open in Finder. The panel closes afterwards. More than 20 files ask first, in a card inside the panel (reference screen 8): "Open 25 files?", **Cancel**, **Open 25 Files**.
- **Right-click** acts on the whole selection when the file is part of it, otherwise on that file alone. The selection itself does not change.

## 7. Doing it without dragging (agreed: decision 22)

The HIG asks for "alternative ways to accomplish drag-and-drop actions". Easy Catch offers two, in the right-click menu and as glass
buttons in the selection bar (`Share · Copy · Clear`):

| Action | What it does |
|---|---|
| **Copy** (⌘C) | Puts the selected files on the clipboard; paste them in Finder, Mail, Slack and so on. Works across folders like drag |
| **Share…** | Opens the macOS share menu (AirDrop, Mail, Messages and the rest the user has) for the selected files |

Copy puts one file URL per file on the clipboard (decision 32). Spike 3: pasting attached the files in every app tried.

## 8. Folders (agreed: decisions 20, 21)

- **Sidebar:** click a folder to show it. The current folder is highlighted.
- **+ Add Folder…** opens the macOS folder picker. **Settings → Folders** (decision 48) also adds, removes, reorders and renames labels: rename in place (double-click, Return saves, Esc cancels), reorder by dragging or with Move Up and Move Down, remove with no question (files are never touched).
- **First run:** Downloads and Desktop suggested and ticked; **Add 2 Folders** asks macOS for access to each.
- **Folder missing:** the sidebar row shows `exclamationmark.triangle`; the file area offers **Locate…** and **Remove from List**.
- **Live updates:** new files appear without reopening the panel (*spike 5*).

## 9. Accessibility (agreed: brief, done criterion 9)

- Everything in this document works with the keyboard alone.
- VoiceOver: each file reads its name, kind and date, then "selected" when it is. The selection bar reads its count.
  The hover circle is a button labelled "Select" / "Deselect".
- Reduce Motion: see `MOTION.md`. Reduce Transparency: glass controls fall back to solid (system behaviour).
