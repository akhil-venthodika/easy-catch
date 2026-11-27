# Easy Catch: sound

> Status: **agreed** (sounds picked by ear in the running app) · 2026-11-24 · decision 9 (see [README.md](README.md)) · motion pairing in [MOTION.md](MOTION.md)

Sound confirms the one moment you can't always see: the files arrived.
It is **off by default** and never plays for things that happen often.

## 1. Events (agreed: decision 9)

| Event | Plays when | Notes |
|---|---|---|
| **Drop** | The drag ends with any result other than cancelled (`.ended(operation)`, decision 31) | Not played when the drag is cancelled with Esc or dropped on an app that refuses the files. Checked in spike 3 |

Silent: **picking files up** (Akhil, 2026-11-25, decision 50: only the drop makes a sound), **a folder that can't be found** (an error sound was built, then removed after Akhil's hand test, 2026-11-26: the warning symbol already says it; a refused folder has no event either), opening and closing the panel, selecting, switching folders or views, Copy, Share, Clear.

## 2. Rules (proposed)

- **Off by default.** One switch in Settings → Sound: "Play sound effects".
- **Quiet and short.** Each sound is under 0.3 s of audible sound and sits well below the system alert volume.
- **Follows the Mac.** If the system setting "Play user interface sound effects" is off, Easy Catch stays silent too. This comes free: macOS itself mutes sounds played through `AudioServicesPlaySystemSound` (spike 4, decision 33), so the app never reads the setting. `NSSound` would not follow it, which is why it isn't used.
- **Never the only signal.** Every sound has a visual partner (the stack), so muted Macs lose nothing.

## 3. Where the sounds come from (agreed: decision 24)

**MVP: macOS system sounds,** played with `AudioServicesPlaySystemSound` from `/System/Library/Sounds/<Name>.aiff` (decision 33), never copied into the app,
so there is nothing to license. Starting picks, chosen by ear in the running app:

| Event | Starting pick |
|---|---|
| Drop | Glass (Akhil's pick by ear, 2026-11-25, after hearing Bottle, Pop, Tink, Glass and Ping; the file is 1.65 s with its tail, so how much of it is audible is for the hand test, §2 asks for short sounds) |

**Later:** a custom set made for Easy Catch (short sounds as one family).

The macOS system sounds on this Mac (`/System/Library/Sounds`):
Basso, Blow, Bottle, Frog, Funk, Glass, Hero, Morse, Ping, Pop, Purr, Sosumi, Submarine, Tink.
Measured file lengths include their tails: Tink 0.56 s, Bottle 0.77 s, Basso 0.77 s, Pop 1.63 s, Glass 1.65 s, Funk 2.16 s.
