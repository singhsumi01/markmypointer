# Changelog

All notable changes to MarkMyPointer are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-17

First public release.

### Added
- Ring that follows the pointer, in twelve styles: Icon, Swirl, Solid, Dashed, Dotted, Double, Filled, Arc,
  Orbit Dots, Segmented, Dual Arc and Comet. Swirl is the default, with rotation.
- Animations: rotate, pulse or both, with rotation and pulse speed controls and a reverse-direction option.
  Animations stop when Reduce Motion is on.
- Pointer glyph inside the ring: None (default), Arrow, Crosshair or Dot, with a size control.
- Left-click and right-click colours, and a style colour for the Swirl style. Primary colour #1559EA.
- Click ripple on each press.
- Pointer trail: a fading tail in the ring's colour. Off by default.
- Spotlight: dims the screen except a circle around the pointer. It stays on until turned off. Menu item and
  shortcut (⌃⌥S by default).
- Hide ring in spotlight: an option that hides the ring while the spotlight is on. Off by default.
- Show modes: always, after the pointer rests (with an idle-time setting), or only when the shortcut is pressed.
- Global shortcut, default ⌃⌥H. Change it in Settings. Press Esc to cancel, Delete to turn it off, or Reset to
  restore the default. A short list of common macOS shortcuts is refused.
- Preset links: Copy Preset Link copies a `markmypointer://preset` link. Opening a link asks for confirmation
  before it changes any settings.
- Menu bar item with the current state, show or hide, spotlight, Settings, Welcome and Quit.
- First-run welcome covering every option. Each step can be skipped, and anything skipped can be changed later
  in Settings.
- Settings window with a live preview, grouped sections and an About section (version, build, copyright and
  website).
- Open at login, through Login Items.
- Bundled app icon.
- Update check: reads the latest release from GitHub once a day, and when you choose Check now or Check for Updates.
  A newer release shows as a dot on the menu bar icon, as Update available in the menu, and as a notice at the bottom
  of the Settings sidebar with a View Release button. On by default; switch it off under General.
- Font setting under General: Geologica (default), Josefin Sans, Bricolage Grotesque, Edu AU VIC WA NT Hand, or the
  system font. The chosen font applies to every label, button, pop-up, menu and alert.

### Changed
- Settings has a sidebar with six pages: Ring, Cursor, Motion, When it shows, General and About. The chosen page's
  options show on the right. The Ring, Cursor and Motion pages each show a live preview.
- Settings window height fits its content, and the sidebar highlight has an inner margin.
- Rotation, pulse and click ripples run on the GPU. The ring does not flicker and idles at under 1% CPU.
- Settings open at the top of the window.
- Text uses Geologica by default, through one font source. All four bundled typefaces are under the SIL Open Font
  Licence, and the app falls back to the system font if they cannot be loaded.
- The welcome window uses the same layout as Settings: a sidebar of steps on the left, each step's options on the
  right, and a footer with Skip setup, Back and Continue.
- Settings and the welcome window share one sidebar and card style (`SidebarKit`).
- Control columns line up on the right edge of each page, and the window fits its content.

### Security
- Every numeric preference is clamped to a fixed range when it is read, and the sliders use the same ranges. A
  damaged or hand-edited value cannot break the window.
- The app runs in the App Sandbox. Its only network use is the update check: one GET request to GitHub's public
  release API, once a day and on demand, with no account or identifier. It reads no screen, keyboard, microphone or
  clipboard content, and needs no Accessibility or Input Monitoring permission. Preset links are the only input it
  accepts from outside, and they are validated. See [SECURITY.md](SECURITY.md).
