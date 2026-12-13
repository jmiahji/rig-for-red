<p align="center"><img src="docs/icon.png" width="160" alt="Rig for Red icon"></p>

# Rig for Red

A tiny macOS menu bar app that turns your whole screen red, and back, with one click or one shortcut.

On a submarine, "rig for red" is the order to switch the control room to red light so the crew keeps its night vision. This does the same for your Mac: green and blue are switched off at the display level, so the screen gives off no blue light at all. It is the desktop version of the iPhone and iPad accessibility shortcut (triple-click the side button with **Color Filters → Color Tint** set to red).

Night Shift only warms the screen. Rig for Red removes blue and green completely.

## Download

From the [Releases](../../releases/latest) page, get either:

- **RigForRed-x.y.pkg**: double-click it and follow the installer. It puts Rig for Red in your Applications folder.
- **RigForRed-x.y.zip**: unzip it and drag **Rig for Red** into your Applications folder yourself.

Then open Rig for Red from Applications. Both downloads are signed and notarized by Apple, so they open without warnings.

Requires macOS 13 Ventura or later. Runs natively on Apple silicon and Intel.

## Use

| | |
|---|---|
| **Click** the porthole icon in the menu bar | Red on / off |
| **⌃⌥⌘R** (Control-Option-Command-R), from any app | Red on / off |
| **Right-click** the icon | Menu: Launch at Login, Quit |

When red is on, the menu bar icon turns into a solid red dot. Quitting the app always restores normal color.

## How it works

Rig for Red sets each display's gamma table so the red channel runs at full range and green and blue are capped at zero (`CGSetDisplayTransferByFormula`). It covers every connected display. macOS resets the gamma table after sleep, when displays change, and sometimes when Night Shift or True Tone adjusts, so while red is on the app reapplies it every 2 seconds and right after those events. Turning it off calls `CGDisplayRestoreColorSyncSettings`, which returns each display to its own color profile.

The app needs no permissions: no Accessibility, no Screen Recording, no network access. Screenshots and screen recordings are unaffected, because the change happens after the image is drawn.

## Build from source

Needs the Xcode command line tools (`xcode-select --install`).

```bash
./build.sh install
```

That builds a universal app into `build/`, signs it with your certificate (or ad-hoc if you have none), copies it to `~/Applications` and launches it.

`./release.sh` builds, notarizes and packages a release as a .zip and a .pkg in `build/`. It needs a Developer ID Application certificate and a notarytool keychain profile named `notary` (or set `NOTARY_PROFILE`). The .pkg also needs a Developer ID Installer certificate; without one it is skipped.

## License

MIT. See [LICENSE](LICENSE).

---

Rig for Red is part of [CISU](https://cisu.co), a line of audio plugins and Mac utilities.
