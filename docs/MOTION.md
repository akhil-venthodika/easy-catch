# Easy Catch: motion

> Status: **agreed** (values to tune in the running app) · 2026-11-24 · interaction in [INTERACTION.md](INTERACTION.md) · look in [DESIGN_LANGUAGE.md](DESIGN_LANGUAGE.md)
> **Proposed** = a starting value to check in the running app. **Open** = needs Akhil's call. SwiftUI names are the intended APIs.

Motion explains a change: something appeared, something got selected, something moved. It is short and never decorative.
Anything the system already animates (opening the panel, Quick Look, the share menu, glass controls) is left to the system.

## 1. Tokens (proposed)

| Token | Value | Use |
|---|---|---|
| `motion.quick` | 0.12 s, ease-out | Hover circle in/out, button press |
| `motion.standard` | SwiftUI `.snappy` (about 0.25 s) | Selecting, grid ↔ list, selection bar in/out |
| `motion.gentle` | SwiftUI `.smooth` (about 0.35 s) | New file arriving, folder switch |

No bounce, except where §3 decides otherwise. Durations are checked in the running app, not in Figma.

## 2. What moves (proposed)

| Moment | Motion | Reduce Motion |
|---|---|---|
| Panel opens / closes | System (`MenuBarExtra`) | System |
| Hover circle appears | Fade in, `motion.quick` | Same (fades are fine) |
| File selected | Grey well and accent pill fade in; check scales 0.8 → 1, `motion.standard` | Fade only |
| Selection bar appears / goes | Slides up 8 pt and fades in; reverse on clear, `motion.standard` | Fade only |
| Selection count changes | Number rolls (`contentTransition(.numericText())`) | Number swaps |
| Grid ↔ list | Crossfade, `motion.standard` | Instant |
| Switch folder | Content crossfades, `motion.gentle` | Instant |
| New file arrives | Fades in and settles from 96 % scale, `motion.gentle` | Fade only |
| Drag starts | See §3 | Static drag image |
| Quick Look, share menu | System | System |

## 3. Drag pick-up (agreed: decision 23)

The one signature moment. When a drag starts, the selected thumbnails (including ones from other folders) **gather into a small
fanned stack under the pointer** with the count badge, in about 0.25 s (`motion.standard`). The stack shows at most 3–4 thumbnails,
slightly rotated, the front one on top.

- Silent: picking files up makes no sound (`SOUND.md`, decision 50).
- **Agreed values (decision 47, Figma `70:3314`):** 250 ms, ease-out; the files start up to 52 pt from the pointer without tilt and settle into the
  fan (0° / −8° / +7° / −13°). Most of the move happens in the first 100 ms. It starts as the drag lifts off and is tied to elapsed time:
  in spike 8 the first step came about 108 ms after the drag began.
- **Reduce Motion:** the stack appears at once, already gathered; the tilt stays (a shape, not a movement).
- **The dragged files in the panel** fade to 50 % while the drag lasts and back to full when it ends, dropped or not: 0.12 s (`motion.quick`),
  at once under Reduce Motion. When a drag is cancelled (Esc, or a target that refuses the files) macOS flies the picture back to where the drag began.
- **Fallback:** the spike (decision 47) showed a custom stack works when the drag is started in AppKit, so the system drag image and badge are no longer the plan.
  If a later macOS stops allowing it, the system image and badge are still what 4a shipped.

## 4. Rules

- Respect **Reduce Motion**: no slides or scales, fades only (see the table).
- Nothing loops or moves on its own while the panel is idle.
- Motion never delays an action: a click selects at once; the animation follows.
