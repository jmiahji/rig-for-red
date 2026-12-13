<p align="center"><img src="docs/icon.png" width="160" alt="Rig for Red icon"></p>

# Rig for Red

A tiny Mac menu bar and Windows taskbar app that turns your whole screen red, and back, with one click or one shortcut.

On a submarine, "rig for red" is the order to switch the control room to red light so the crew keeps its night vision. This does the same for your Mac: green and blue are switched off at the display level, so the screen gives off no blue light at all. It is the desktop version of the iPhone and iPad accessibility shortcut (triple-click the side button with **Color Filters → Color Tint** set to red).

Night Shift only warms the screen. Rig for Red removes blue and green completely.

## Download

From the [Releases](../../releases/latest) page, get either:

- **RigForRed-x.y.pkg**: double-click it and follow the installer. It puts Rig for Red in your Applications folder.
- **RigForRed-x.y.zip**: unzip it and drag **Rig for Red** into your Applications folder yourself.

Then open Rig for Red from Applications. Both downloads are signed and notarized by Apple, so they open without warnings.

Requires macOS 13 Ventura or later. Runs natively on Apple silicon and Intel.

### Windows

Get **RigForRed-x.y-Setup.exe** from the same page and run it. It installs for your user account only, so it doesn't ask for an administrator password, and it adds Rig for Red to the Start menu and to **Settings → Apps** for uninstalling.

The Windows version isn't code-signed yet, so the first time you run the installer Windows SmartScreen may say "Windows protected your PC". Click **More info**, then **Run anyway**.

Requires Windows 10 or 11.

## Use on Mac

| | |
|---|---|
| **Click** the porthole icon in the menu bar | Red on / off |
| **⌃⌥⌘R** (Control-Option-Command-R), from any app | Red on / off |
| **Right-click** the icon | Menu: Launch at Login, About, Quit |

When red is on, the menu bar icon turns into a solid red dot. Quitting the app always restores normal color.

## Use on Windows

| | |
|---|---|
| **Click** the porthole icon in the notification area | Red on / off |
| **Ctrl+Alt+Shift+R**, from any app | Red on / off |
| **Right-click** the icon | Menu: Start with Windows, About, Quit |

The porthole glows red while red is on. Windows 11 often puts new icons under the **^** arrow at the right end of the taskbar; drag the porthole onto the taskbar to keep it in view. Quitting the app always restores normal color.

## How it works

**Mac:** Rig for Red sets each display's gamma table so the red channel runs at full range and green and blue are capped at zero (`CGSetDisplayTransferByFormula`). It covers every connected display. macOS resets the gamma table after sleep, when displays change, and sometimes when Night Shift or True Tone adjusts, so while red is on the app reapplies it every 2 seconds and right after those events. Turning it off calls `CGDisplayRestoreColorSyncSettings`, which returns each display to its own color profile.

The app needs no permissions: no Accessibility, no Screen Recording, no network access. Screenshots and screen recordings are unaffected, because the change happens after the image is drawn.

**Windows:** Rig for Red passes the whole screen through a colour matrix that keeps red and drops green and blue, using the Windows Magnification API (`MagSetFullscreenColorEffect`, the same mechanism as Windows' own colour filters). The effect belongs to the app, so Windows removes it as soon as the app quits, even if it crashes. If you also use Windows' own colour filters (Settings → Accessibility → Color filters), turn those off while using Rig for Red, because only one of them can apply at a time.

## Build from source

Needs the Xcode command line tools (`xcode-select --install`).

```bash
./build.sh install
```

That builds a universal app into `build/`, signs it with your certificate (or ad-hoc if you have none), copies it to `~/Applications` and launches it.

`./release.sh` builds, notarizes and packages a release as a .zip and a .pkg in `build/`. It needs a Developer ID Application certificate and a notarytool keychain profile named `notary` (or set `NOTARY_PROFILE`). The .pkg also needs a Developer ID Installer certificate; without one it is skipped.

`windows/build.sh` builds the Windows app and its installer, from a Mac or Linux machine, into `build/`. It needs MinGW-w64 and NSIS (on a Mac: `brew install mingw-w64 makensis`). The Windows icons and installer art in `windows/assets` come from `tools/make-windows-icons.py` (needs Pillow).

## License

MIT. See [LICENSE](LICENSE).

---

Rig for Red is part of [CISU](https://cisu.co), a line of audio plugins and desktop utilities. Questions and bug reports: [hello@cisu.co](mailto:hello@cisu.co).
