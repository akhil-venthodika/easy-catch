# Easy Catch: app icon layers

The icon is a folder with three documents. One is lifted out and carries the selection tick from the grid.
Source: Figma, file Iterations & Ideas (the maintainer's Figma file, not public),
page **App icon**, artboard "B · The pull" (the first version is kept there as "B (v1)"). The five frames named
`export · …` below it are what these files come from.

## The layers

Each file is a 1024 × 1024 canvas with one layer in its place, a transparent background, and no shadows, blurs or
gradient background. Icon Composer adds its own glass, shadow and highlight, and the background. Layers are
numbered from back to front.

| File | What it is |
|---|---|
| `1-folder-back.svg` | The folder's back panel and tab |
| `2-documents-behind.svg` | The two documents fanned behind |
| `3-lifted-document.svg` | The document lifted out, in front of them |
| `4-folder-front.svg` | The folder's front flap, which covers the documents' lower part |
| `5-selection-tick.svg` | The selection circle with its check, on the lifted document's corner |

Colours: Classic Blue `#0F4C81` for the tick, light blues for the folder and documents, white for the lifted
document. The background in the Figma artboard is a gradient from `#3474BA` to `#0F4C81`; it is **not** in these
files, so set it in Icon Composer.

## The icon in the build (flat, 2026-11-27)

The app's `AppIcon` set (`EasyCatch/EasyCatch/Assets.xcassets/AppIcon.appiconset`) holds a **flat** version of this
icon, so the build has an icon without an Icon Composer file. `AppIcon-flat.svg` is the five layers over the
background gradient as a **full-bleed square**: Apple's Human Interface Guidelines (app icons, updated 2026-10-28)
say macOS masks the corners itself, that a pre-masked shape makes edges look jagged, and that the system adds its own
effects, so it has no shape mask and no shadow. From a flat image the system makes the dark, clear and tinted
variants itself (Apple: it "attempts to segment your icon" into foreground and background).

Rebuild it after changing a layer: `./make-flat-icon.sh` (macOS tools only: Python and Quick Look). It writes
`AppIcon-flat.svg` and the ten sizes the set needs (16 to 1024 px), each rendered from the vector. Checked: the
script reproduces the committed files byte for byte; the files are sRGB and their gradient ends are exactly
`#3474BA` and `#0F4C81`; the archive build carries `AppIcon.icns` and `Assets.car`; macOS draws it with its own
rounded shape and shadow, with no grey frame. **Not seen yet:** the dark, clear and tinted versions macOS makes from it.

## Make the icon file (Akhil's step, in Icon Composer)

Optional now: a layered Icon Composer file gives the Liquid Glass look and lets the dark and mono variants be set by
hand instead of by the system.

Follows Apple's guide,
[Creating your app icon using Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer).

1. Open Icon Composer: in Xcode, **Xcode ▸ Open Developer Tool ▸ Icon Composer**.
2. Save the file as **`AppIcon`** (File ▸ Save). The name must match the App Icon field in the Xcode target.
3. Click the Document button (top right) and, in the Document inspector, choose the platforms the app supports:
   macOS only (Apple's example is "iOS Only"; the macOS menu text was not checked).
4. Drag the five SVG files from Finder into the sidebar. Each becomes a layer.
5. Icon Composer allows at most **four groups**. Group them from back to front like this:
   1. `1-folder-back`
   2. `2-documents-behind` and `3-lifted-document` (keep 3 above 2)
   3. `4-folder-front`
   4. `5-selection-tick`
6. Set the background: select the icon file in the sidebar, then **Color ▸ Fill ▸ Gradient**, from `#3474BA` to
   `#0F4C81`, top to bottom.
7. Check each look under the canvas: **Default**, **Dark**, **Mono** (with clear and tinted under Options). The tick
   and the light folder may need their own colours in Dark and Mono. The Effects buttons (26 and 27) compare how
   macOS 26 and macOS 27 draw it; the app's minimum is macOS 26.
8. Look at it small: pick a small size in the "Select preview size" menu. In Figma the tick shrinks to a dot at
   32 px and the folder with documents still reads.

## Add it to the Xcode project

1. Drag `AppIcon.icon` into `tools/easy-catch/EasyCatch/EasyCatch/` (the project's folders are synced, so Xcode
   picks it up).
2. In the target's **General** tab, under App Icons and Launch Screen, check the App Icon field says `AppIcon`.
3. Apple notes the Icon Composer file replaces an `AppIcon` asset catalog. The project's `AppIcon.appiconset` holds
   the flat icon; remove it once the Icon Composer icon shows in a build.
