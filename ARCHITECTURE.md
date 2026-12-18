# Architecture

MarkMyPointer is a menu bar app for macOS 13 or later. It is written in Swift with AppKit, uses no third-party
dependencies, and is built with Swift Package Manager.

## System overview

```mermaid
flowchart LR
    User((User))
    subgraph App["MarkMyPointer (menu bar, no Dock icon)"]
        AD["AppDelegate<br/>main.swift"]
        PC["PreferenceControls<br/>shared controls"]
        SW["SettingsWindow"]
        OB["Onboarding<br/>welcome steps"]
        CH["CursorHighlighter<br/>60 Hz tick"]
        RS["RingStack<br/>RingView + GlyphView"]
        HK["HotKey<br/>Carbon"]
        PR["Prefs / Defaults / Limits"]
    end
    UD[("UserDefaults<br/>on this Mac")]
    OS["macOS<br/>pointer, buttons, shortcuts, login items"]

    User -- "menu, shortcut, clicks" --> AD
    User -- "edits settings" --> PC
    SW --> PC
    OB --> PC
    PC -- "writes" --> PR
    PR -- "reads/writes" --> UD
    PC -- "postNotification preferencesChanged" --> AD
    AD -- "refresh" --> CH
    CH -- "drives" --> RS
    AD -- "register / unregister" --> HK
    HK -- "hot key pressed" --> AD
    CH -- "reads pointer and buttons" --> OS
    AD -- "open at login" --> OS
```

## Launch sequence

```mermaid
flowchart TD
    A([App launches]) --> B[Set accessory policy, no Dock icon]
    B --> C[Build menu bar item and menu]
    C --> D[Wire PreferenceControls to the app delegate]
    D --> E{Global shortcut enabled?}
    E -- yes --> F[Register Carbon hot key]
    E -- no --> G[Leave hot key unregistered]
    F --> H[applyShowMode]
    G --> H
    H --> I{Show mode is Hotkey only?}
    I -- yes --> J[Ring stays hidden]
    I -- no --> K[Start 60 Hz tick and show ring]
    J --> L{Onboarding done?}
    K --> L
    L -- no --> M[Open welcome steps]
    L -- yes --> N([Idle in menu bar])
    M --> N
```

## Show mode decision (every tick)

```mermaid
flowchart TD
    T([Tick, 60 Hz]) --> P[Read pointer and button state]
    P --> Q{Pointer moved?}
    Q -- yes --> R[Record time of last move]
    Q -- no --> S
    R --> S[Move window if pointer moved or size changed]
    S --> U{New button press?}
    U -- yes and click ripple on --> V[Add ripple layer in button colour]
    U -- no --> W
    V --> W{Buttons held or idle under 1 s?}
    W -- held --> X[Opacity 1]
    W -- idle over 1 s --> Y[Opacity = inactive opacity]
    X --> Z{Show mode is Idle?}
    Y --> Z
    Z -- yes --> AA{Still for idle seconds?}
    AA -- yes --> AB[Window visible]
    AA -- no --> AC[Window hidden]
    Z -- no --> AB
```

## Changing a setting

```mermaid
sequenceDiagram
    actor U as User
    participant C as PreferenceControls
    participant P as Prefs
    participant N as NotificationCenter
    participant A as AppDelegate
    participant H as CursorHighlighter
    participant S as Open windows (Settings, welcome)

    U->>C: Changes a control
    C->>C: Ignore if loading from prefs (syncing)
    C->>P: Save the new value (clamped on read)
    C->>N: post preferencesChanged
    N->>A: observer
    A->>H: refresh() caches settings and applies the ring
    N->>S: observers refresh their previews
```

## Changing the shortcut

```mermaid
sequenceDiagram
    actor U as User
    participant C as PreferenceControls
    participant A as AppDelegate
    participant H as HotKey
    participant P as Prefs

    U->>C: Clicks the shortcut button
    C->>C: Record next key press
    alt Esc
        C->>C: Cancel recording
    else Delete
        C->>A: onShortcutDisable
        A->>H: unregister
        A->>P: hotKeyEnabled = false
    else Key with a modifier
        C->>A: onShortcutChange(code, modifiers)
        A->>A: Refuse reserved combinations
        A->>H: register(new combination)
        alt Accepted by the system
            A->>P: save code, modifiers, enabled = true
            A-->>C: true, recording stops
        else Refused
            A->>H: restore previous shortcut
            A-->>C: false, beep, keep recording
        end
    end
```

## Click ripple

```mermaid
flowchart LR
    A([Button pressed]) --> B{Click ripple on?}
    B -- no --> Z([Nothing])
    B -- yes --> C[Create ring layer at pointer]
    C --> D[Animate scale 1 to 2.5 and opacity to 0 over 0.5 s]
    D --> E[Remove layer when done]
```

## Layout

```
Package.swift                 Swift package: one executable target, "MarkMyPointer"
Sources/MarkMyPointer/
  main.swift                  App delegate: menu bar, global shortcut, window wiring
  AppInfo.swift               Product name, company, website, version, menu and alert copy
  Preferences.swift           Typed settings over UserDefaults, plus the Defaults table
  PreferenceControls.swift    Every settings control, shared by Settings and the welcome steps
  SettingsWindow.swift        Settings window: sidebar with six pages (Ring, Cursor, Motion, When it shows, General, About)
  SidebarKit.swift            Shared sidebar, page heading, card page and nav entry used by Settings and the welcome window
  Onboarding.swift            Welcome steps: welcome, look (with font), motion, when it shows, start, finish
  CursorHighlighter.swift     Ring styles, the ring and glyph views, the tick loop, the preview
  HotKey.swift                Global shortcut (Carbon), reserved combinations, key names
  Overlay.swift               Full-screen click-through layer: pointer trail and spotlight
  UpdateCheck.swift           Reads the latest GitHub release and compares versions
  PresetLink.swift            markmypointer://preset links: build, validate, apply after confirmation
  LoginItem.swift             Open at login (SMAppService)
  Components.swift            Shared controls (switch, buttons, card, row, badge)
  UITheme.swift               Design tokens: colour, space, radius, type size, metrics, timing
  Typography.swift            Typeface helpers (AppFont): typeface choice (Geologica default), system fallback
Resources/
  Fonts/*.ttf                 Bundled typefaces (Geologica, Josefin Sans, Bricolage Grotesque, Edu AU VIC WA NT Hand)
  Fonts/OFL-*.txt             Licence for each bundled typeface
  Images/ring-icon.png        Original artwork for the Icon ring style (drawn in code)
  Icon/AppIcon.icns           App icon
  Entitlements/MarkMyPointer.entitlements  App Sandbox entitlement
scripts/
  bundle.sh                   Builds the release binary, signs it and wraps it into the .app bundle
  release.sh                  Developer ID signing, notarisation and stapling (needs a certificate)
  install.sh                  Checks a release zip against SHA256SUMS and installs it
.githooks/commit-msg          Rejects commit messages that credit an AI tool (enable per clone)
.github/workflows/            commit-policy.yml checks every commit on push and pull request
```

## Runtime pieces

- **Menu bar item (`AppDelegate`).** The app runs as an accessory app (`LSUIElement`), with no Dock icon.
  The menu shows the current state, the show/hide action with its shortcut as a key hint, Spotlight, Copy Preset
  Link, Check for Updates, Settings, Welcome and Quit. The status icon changes between on and off, and shows a small
  accent dot while a newer release is known. **Update available** appears at the top of the menu while it is.
- **Ring window (`CursorHighlighter`).** A borderless, click-through window at screen-saver level, sized to
  the ring. A 60 Hz timer reads the pointer position and button state, moves the window only when the
  pointer moves, and sets the ring's opacity and the window's visibility when those change.
- **Ring drawing (`RingView`, `GlyphView`).** The ring draws its geometry once into its own layer. Rotation
  and pulse are Core Animation transforms on that layer, so the animation runs on the GPU and the ring is
  not redrawn while it moves. Click ripples are short-lived layers that grow and fade. The pointer glyph is
  a separate view above the ring, so it never rotates.
- **Preferences (`Prefs`, `Defaults`, `Limits`).** Every setting is a typed property over `UserDefaults`. Numeric
  values are clamped to the ranges in `Limits` when they are read, and the sliders use the same ranges. Defaults live
  in one table.
- **Shared controls (`PreferenceControls`).** One set of controls writes straight to `Prefs` and posts
  `Notification.Name.preferencesChanged`. Settings and the welcome steps both use these controls, so the
  two never disagree. The window reloads controls from `Prefs` before it is shown.
- **Update check (`UpdateCheck`, `AppDelegate`).** Reads the latest release from GitHub's public API once a day while
  the app runs, and on demand. The result is stored in `Prefs` (`latestVersion`, `lastUpdateCheck`). `Prefs.availableUpdate`
  is the one answer to "is a newer release known", and the menu, the icon dot and the Settings sidebar all read it.
  A newer release shows an alert once per version. Only github.com release pages are accepted.
- **Shortcut (`HotKey`).** Registered with Carbon `RegisterEventHotKey`, which needs no extra permission.
  A new combination is saved only if it is not reserved and the system accepts it. Esc cancels recording,
  Delete turns the shortcut off, and Reset restores the default.
- **Welcome (`OnboardingWindowController`).** Six steps in the same sidebar layout as Settings, with Skip setup on every
  step except the last. Steps cross-fade. Skip and close both mark onboarding as done, so it does not reappear on its own.

## Design system

Colour, spacing, radius, type size, component metrics and timing are defined in `UITheme.swift` and used
everywhere. Do not add literal values to views. Add a token and use it.

- Primary colour: #1559EA (light), lifted to #4D86F5 in dark mode.
- Light and dark values are defined together with `UI.dynamic(light:dark:)`.
- Text uses the chosen typeface through `AppFont.font` alone, at the sizes in `TypeSize`. Pop-up items, menus and alerts
  are restyled through `AppFont` too, so no view sets its own font. Geologica is the default; the choice is
  stored in `Prefs.typeface`. If the bundled file cannot
  be loaded, it falls back to the system font.
- Animations respect Reduce Motion: rotation and pulse stop when the system setting is on.

## Privacy and security

- One optional network request. The update check reads the latest release from GitHub's public API, once a day when on
  and on demand. The About website button and the update check's release page open in the browser only when clicked.
- The app reads no keyboard input and needs no Input Monitoring permission.
- The app runs in the App Sandbox with the hardened runtime. Its entitlements file is
  `Resources/Entitlements/MarkMyPointer.entitlements`, and `scripts/bundle.sh` signs with it.
- Preferences stay in the user's defaults on the user's Mac.
- A short list of common macOS shortcuts is refused, so the app does not shadow them. Other conflicts cannot be detected.

## Build and release

- `./scripts/bundle.sh` builds the release binary and writes `build/MarkMyPointer.app`. The product name, bundle
  identifier, version, build number, company and copyright are set at the top of the script.
- The bundle is ad-hoc signed. `scripts/release.sh` signs with a Developer ID and notarises, once a certificate is available.
- Versions follow Semantic Versioning, and every release is listed in `CHANGELOG.md`.

## Adding a ring style

1. Add a case to `RingStyle` and its `title`.
2. Draw it in `RingView.paintRing()`. Use `RingMetric` constants for any geometry.
3. Settings and the welcome steps pick it up automatically from `RingStyle.allCases`.
