# Easy Catch

A menu bar app for macOS. It shows the folders you pick in one panel, with real previews, and lets you
select files from any of them and drag them all out in one go.

Free and open source, MIT licence.

## Why

A Dock stack shows one folder, and you can drag **one file at a time**. Getting three files from Downloads
and one from Desktop into an email means juggling Finder windows. Easy Catch keeps your selection while you
move between folders, so you pick two files in Downloads, switch to Desktop, pick one more, and drag all
three out in a single drag.

## What it does

- Lives in the menu bar, no Dock icon. A click opens a panel with a sidebar of your folders. A right-click on the icon
  shows Settings… and Quit Easy Catch.
- Folders open inside the panel: double-click one to go in. A Back button, ⌘↑ and the path at the top take you back, and a
  long path folds into a menu. Each sidebar folder remembers where you were until you quit.
- Grid or list view. Sort by Name, Kind, Date Added, Date Modified or Size. Date groups (Today, Yesterday,
  Previous 7 Days, Earlier) when sorted by date.
- Real thumbnails for pictures, PDFs and videos. Space opens a Quick Look preview.
- Click, ⌘-click, ⇧-click, ⌘A, the arrow keys and Esc work as in Finder. A selection circle appears on hover.
- The selection carries across folders and levels, and a double-click into a folder keeps it. A bar shows the count,
  with Share…, Copy and Clear. The count opens a list of the folders that hold selected files; a row goes to that folder.
- Drag the selection out to another app, where it arrives as copies. Or copy it (⌘C) and paste.
- A file saved into a folder you watch appears in the open panel.
- Settings: launch at login, your folders, view options, light / dark / system appearance with an accent
  colour, and an optional drop sound (off by default).

## Requirements

macOS 26 or later. The release build contains code for Apple silicon and Intel; it has only been tested on
Apple silicon.

## Install

Download the DMG from [Easy Catch's page on tools.akhilv.com](https://tools.akhilv.com/tools/easy-catch/).

Easy Catch is **not signed or notarized by Apple**, so macOS blocks the first launch. The download page
explains how to open it.

## Privacy

Easy Catch has no network access: it runs in the App Sandbox without the network entitlement. It works only in
the folders you choose, plus Downloads, which macOS asks you to allow. macOS grants that access as read-write
(you can see it with `codesign -d --entitlements -`), but today the app only reads: it does not move, rename or
delete your files. Easy Catch itself sends nothing anywhere.

## Build from source

You need Xcode 27.2 (Swift 6.4.2). There are no third-party dependencies, only Apple frameworks.

```
cd EasyCatch
xcodebuild -project EasyCatch.xcodeproj -scheme EasyCatch -destination 'platform=macOS,arch=arm64' build
```

Run the unit tests:

```
xcodebuild -project EasyCatch.xcodeproj -scheme EasyCatch -destination 'platform=macOS,arch=arm64' \
  -only-testing:EasyCatchTests test
```

## In this repository

- `EasyCatch/` the Xcode project: the app and its tests.
- `docs/` the brief, architecture, design language, interaction rules, motion, sound and voice (start with `docs/README.md`).
- `design/icon/` the app icon's layers and how the flat icon in the app is made.

## Credits and licences

Code: [MIT](LICENSE), © 2026 Akhil Venthodika.

The app uses Apple's SF Symbols and system sounds through macOS. Neither is included in this repository.
