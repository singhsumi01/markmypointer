# Security

MarkMyPointer is a small, local menu bar app. It draws a ring around the pointer and stores a few display settings.
It does not capture the screen, read input, use the microphone or connect to the internet, so its security
surface is small. Even so, we want every claim below to be easy to check.

## Reporting a vulnerability

**Report security vulnerabilities privately. Do not open a public issue, pull request, discussion or post
for a vulnerability.** A public report lets attackers use the problem before users can update.

Send the report through one of these private channels:

- The contact form on [synbussolutions.com](https://synbussolutions.com), marked "Security".
- GitHub's private vulnerability reporting, once the repository publishes it. Use the **Report a vulnerability**
  button on the Security tab.

Include:

- The MarkMyPointer version (Settings > About) and your macOS version.
- The steps to reproduce, and any proof of concept.
- The impact you expect.

We read every report and reply as soon as we can. We do not yet publish a fixed response time.

Public issues, pull requests and discussions are for bugs, hardening ideas that are not vulnerabilities, and
improvements. If you are not sure whether something is a vulnerability, report it privately first.

## What MarkMyPointer guarantees

- **One optional network request.** Once a day, and when you choose Check now, MarkMyPointer reads the latest release
  from GitHub's public API. You can turn the daily check off under General. Nothing identifying is sent. The About
  section's website button opens your browser only
  after you click it.
- **No screen capture.** MarkMyPointer never reads or records the screen.
- **No keyboard reading.** MarkMyPointer registers only the global shortcut you choose. Its key monitor runs only inside
  its own windows (Settings and the welcome steps), while you record a new shortcut, and it never stores a key.
- **No microphone, camera, clipboard or contacts access.**
- **No Input Monitoring or Accessibility permission.** macOS will not ask for either.
- **No telemetry, analytics, crash reporting or accounts.**
- **No secrets.** MarkMyPointer has no API keys, tokens or passwords, and it stores none.
- **Local settings only.** Preferences live in the user's defaults on their Mac: colours, sizes, timing, the show
  mode, the shortcut and two switches.
- **Bounded input.** Every numeric setting is clamped to a fixed range when it is read, so a damaged or
  hand-edited preference cannot make the window unusable. A short list of common macOS shortcuts is refused, so the app does not shadow them. Other conflicts cannot be detected.

## Audit notes

Reviewed on 2026-12-17 against the source in `Sources/MarkMyPointer`.

| Check | Result |
| --- | --- |
| Network calls (`URLSession`, sockets, `URLRequest`) | One GET to `api.github.com` for the latest release: daily when on, and on demand |
| Process or shell execution (`Process`, `system`, `popen`) | None |
| File writes | None. Only user defaults and read-only bundle resources |
| Clipboard | Not accessed |
| Keyboard | Carbon hotkey for the chosen shortcut only. A local key monitor during shortcut recording |
| Screen, camera, microphone | Not accessed |
| Logging | None. No `print`, `NSLog` or `os_log` calls |
| Secrets or credentials | None in source or storage |
| External links | The company website (About) and the release page (update check), each opened only on click |
| Incoming URLs | `markmypointer://preset` only. Malformed links are ignored; settings change only after confirmation |
| Numeric preferences | Clamped to fixed ranges on read |
| Entitlements | App Sandbox, with outgoing network client only for the update check. No file, device or input entitlements |
| Code signing | Ad-hoc signature with the hardened runtime (`codesign --options runtime`). Not notarised |
| Linked frameworks | System frameworks only (AppKit, Carbon, CoreFoundation, CoreGraphics, Foundation, QuartzCore, ServiceManagement) and the Swift runtime that ships with macOS. No third-party code |
| Runtime check | Running app opens a network socket only for the update check, and opens no user files |
| Build | Compiles without warnings from project code |

**Limits we know about**

- The app is ad-hoc signed and not notarised, so macOS warns on first launch. Verify downloads with the published
  checksum before you run them. Public releases should be signed with a Developer ID and notarised with
  `scripts/release.sh`.
- The audit covers the code and a runtime check on one Mac. It is not a formal third-party penetration test. No
  software is 100% secure, so report anything you find privately (see above).
- The ring window sits above other windows and ignores clicks. It can appear in screenshots and recordings.
- Shortcut conflicts with other apps are not visible to MarkMyPointer. Carbon does not report them.
- Preferences are stored as plain values in user defaults. They are not secret, and they are not encrypted.

## Verifying a build

```bash
codesign -dv --verbose=2 build/MarkMyPointer.app   # shows the ad-hoc signature
plutil -p build/MarkMyPointer.app/Contents/Info.plist  # version, bundle identifier and copyright
```

## Supported versions

Only the latest release receives security fixes. Fixes are listed in [CHANGELOG.md](CHANGELOG.md) under Security.
