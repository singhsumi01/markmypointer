<div align="center">

<img src="Resources/Images/app-icon.png" alt="MarkMyPointer logo" width="128">

# MarkMyPointer

**Find your mouse pointer at a glance.**

A free, open-source menu bar app for macOS that draws a ring around your pointer, so you can find it on a busy
screen in a second.

[![Latest release](https://img.shields.io/github/v/release/singhsumi01/markmypointer?style=flat-square&color=1559EA)](https://github.com/singhsumi01/markmypointer/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-1559EA?style=flat-square)](LICENSE)
[![Platform](https://img.shields.io/badge/macOS-13%2B-1559EA?style=flat-square)](#requirements)
[![Update check](https://img.shields.io/badge/updates-GitHub-1559EA?style=flat-square)](#updates)

[**Download for macOS**](https://github.com/singhsumi01/markmypointer/releases/latest)

</div>

---

## Contents

- [Features](#features)
- [Install](#install)
- [First open](#first-open)
- [Quick start](#quick-start)
- [Settings](#settings)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Preset links](#preset-links)
- [Permissions and privacy](#permissions-and-privacy)
- [Updates](#updates)
- [Build from source](#build-from-source)
- [Versions](#versions)
- [Contributing](#contributing)
- [Security](#security)
- [License](#license)

## Features

**Ring**
- **Twelve ring styles:** Icon, Swirl (default), Solid, Dashed, Dotted, Double, Filled, Arc, Orbit Dots, Segmented,
  Dual Arc and Comet.
- **Motion:** rotate, pulse or both, with speed controls and a reverse direction. Animations run on the GPU and stop
  when Reduce Motion is on.
- **Colours:** left-click and right-click colours, plus a style colour for Swirl. The primary colour is `#1559EA`.
- **Size and width:** adjustable diameter, stroke width and inactive opacity.
- **Pointer glyph:** an optional arrow, crosshair or dot at the centre of the ring. Off by default.

**Feedback**
- **Click ripple:** a ring expands from the pointer on each click.
- **Pointer trail:** a fading tail follows the pointer in the ring's colour. Off by default.

**Spotlight**
- **Spotlight Pointer:** dims the screen except a circle around the pointer. It stays on until you turn it off.
- **Shortcut:** ⌃⌥S by default, which you can change.
- **Hide ring in spotlight:** optionally hide the ring while the spotlight is on.

**Control**
- **When it shows:** always, after the pointer rests (with an adjustable idle time), or only when you press the shortcut.
- **Global shortcut:** ⌃⌥H by default, from any app. Change it, turn it off or reset it.
- **Preset links:** copy a link that carries your colour, size, style and glyph. Opening one asks you to confirm.
- **Menu bar:** the icon shows whether the ring is on, and a small dot when an update is available. The menu offers:
  Show or Hide Ring, Spotlight Pointer, Copy Preset Link, Check for Updates, Update available (when a newer release
  exists), Settings, Welcome and Quit.
- **Font:** Geologica by default. Choose Josefin Sans, Bricolage Grotesque, Edu AU VIC WA NT Hand or the system font under General.
- **Welcome:** a short first-run guide with six pages: welcome, look (with the font choice), motion, when it shows,
  start with your Mac (open at login), and finish. Each page covers its options and can be skipped. Reopen it any time from the menu.
- **Open at login:** optional, through Login Items.
- **Updates:** checks GitHub once a day, and on demand from the menu. A newer release shows in the menu and in Settings.

## Install

[![Download](https://img.shields.io/badge/Download-MarkMyPointer%20for%20macOS-1559EA?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/singhsumi01/markmypointer/releases/latest)

1. Download `MarkMyPointer-1.0.0-macOS.zip` and `SHA256SUMS` from the [1.0.0 release](https://github.com/singhsumi01/markmypointer/releases/tag/v1.0.0), or from the latest release linked above.
2. Check the download in Terminal, in the folder where you saved them:
   ```bash
   shasum -a 256 -c SHA256SUMS --ignore-missing
   ```
3. Unzip the file and drag **MarkMyPointer.app** into **Applications**.
4. Open MarkMyPointer. If macOS blocks it, follow [First open](#first-open).

**Requirements:** macOS 13 or later. The app is built and tested on Apple silicon. Intel Macs are not tested.

## First open

MarkMyPointer is not yet signed with an Apple Developer ID or notarised by Apple, so macOS may say that it
**could not be verified** or that it **cannot be opened**. This is expected for this release.

Check the checksum first (step 2 above). Then, once:

1. Open **System Settings > Privacy & Security**, find the message about MarkMyPointer and click **Open Anyway**.
   On macOS 13 or 14 you can also right-click MarkMyPointer in Applications and choose **Open**.

Or, in Terminal, after the checksum passes:

```bash
xattr -dr com.apple.quarantine /Applications/MarkMyPointer.app
```

Or run the installer from a clone of this repository. It checks the checksum, removes the quarantine flag and installs
the app:

```bash
./scripts/install.sh MarkMyPointer-1.0.0-macOS.zip
```

Only do this for a download that passes the checksum.

## Quick start

The first launch opens a short welcome. Every step can be skipped, and anything you skip can be changed later in
**Settings**, from the menu bar icon.

1. **Choose a look:** style, colours, size and width, with a live preview.
2. **Set the motion:** animation, speed and direction, and an optional pointer glyph.
3. **Choose when it shows:** always, after the pointer rests, or only when you press the shortcut.
4. **Start at login (optional).**

Press **⌃⌥H** to show or hide the ring from any app.

## Settings

Settings has a sidebar with six pages: Ring, Cursor, Motion, When it shows, General and About. The Ring, Cursor and Motion pages show a live preview.

| Section | What you can change |
| --- | --- |
| Live preview | See the ring as you change it |
| Ring | Style, style colour, animation, click colours, size, width, inactive opacity |
| Cursor | Pointer glyph and glyph size |
| Motion | Rotation speed, pulse speed, reverse direction |
| When it shows | Show mode, idle time, shortcut, spotlight shortcut, hide ring in spotlight, click ripple, pointer trail |
| General | Font, open at login, update check |
| About | Version and build, copyright and website |

## Keyboard shortcuts

| Shortcut | Action | Default |
| --- | --- | --- |
| ⌃⌥H | Show or hide the ring | On |
| ⌃⌥S | Turn the spotlight on or off | On |

To change a shortcut, open **Settings > When it shows** and press the new combination. A combination needs at least one
modifier key. **Esc** cancels, **Delete** turns the shortcut off, and **Reset** restores the default. Common macOS
shortcuts and the other shortcut are refused.

## Preset links

**Copy Preset Link** (menu bar) copies a link such as:

```
markmypointer://preset?color=1559EA&size=50&style=swirl&glyph=dot
```

Opening the link shows a summary of the preset (style, size and glyph). Settings change only after you choose **Apply**.
Links with a malformed colour are ignored. A preset covers the colour, size, style and glyph only.

## Permissions and privacy

MarkMyPointer asks for **no permissions**. macOS will not prompt you for anything.

| Permission | Needed | Why |
| --- | --- | --- |
| Screen Recording | No | The screen is never captured |
| Accessibility | No | Not used |
| Input Monitoring | No | Keystrokes are not read |
| Microphone | No | Not used |

- **One optional request.** Once a day, and when you choose Check now, MarkMyPointer reads the latest release from
  GitHub's public API. Nothing identifying is sent. Turn the daily check off under General.
- **No telemetry, analytics or accounts.**
- **Sandboxed.** The app runs in the macOS App Sandbox. Its only network entitlement is outgoing, for the update check.
- **Settings stay on your Mac.** Preferences are stored in the app's sandbox container. Nothing else is written to disk.
- **Shortcuts only.** The app listens only for the shortcuts you chose. While you record one, the recorder listens only
  inside MarkMyPointer's own windows.

The full security policy and audit notes are in [SECURITY.md](SECURITY.md).

## Updates

MarkMyPointer checks the latest release on GitHub once a day, and when you choose **Check now** in Settings or **Check for Updates…** in the menu bar. If a newer release exists, the menu bar shows **Update available** and Settings shows the version. Opening the release takes you to GitHub, where you can download and check the new version. The app does not download or install updates itself.

To turn the daily check off, open **Settings > General** and switch off **Check for updates**. Check now still works.

## Build from source

Building needs the Command Line Tools (`xcode-select --install`). Full Xcode is not required.

```bash
git clone https://github.com/singhsumi01/markmypointer.git && cd markmypointer
swift build -c release       # compile
./scripts/bundle.sh          # build build/MarkMyPointer.app with the current version
open build/MarkMyPointer.app
```

The source layout is described in [ARCHITECTURE.md](ARCHITECTURE.md).

## Versions

MarkMyPointer uses [Semantic Versioning](https://semver.org/). Each release is listed in [CHANGELOG.md](CHANGELOG.md).
The app shows its version and build in **Settings > About**, for example `1.0.0 (build 20261218.01)`. The build number is
the date followed by a two-digit counter, so each build sorts after the one before it.

## Contributing

Bugs, ideas and improvements are welcome as issues, pull requests and discussions. Read
[CONTRIBUTING.md](CONTRIBUTING.md) before you start.

## Security

**Report security vulnerabilities privately**, not in a public issue. See [SECURITY.md](SECURITY.md) for the private
route.

## License

MarkMyPointer is released under the [MIT License](LICENSE).
Copyright (c) 2026 [Synbus Solutions](https://synbussolutions.com).
