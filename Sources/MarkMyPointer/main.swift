import AppKit

/// Menu-bar (LSUIElement) app: cursor highlight ring, settings and welcome steps.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let highlighter = CursorHighlighter()
    private let hotKey = HotKey(id: 1)
    private let spotlightHotKey = HotKey(id: 2)
    /// One set of controls, shared by Settings and the welcome steps.
    private let controls = PreferenceControls()

    private lazy var settings = SettingsWindowController(controls: controls)

    private lazy var onboarding: OnboardingWindowController = {
        let c = OnboardingWindowController(controls: controls)
        c.onComplete = { [weak self] in self?.refreshMenu() }
        return c
    }()

    private let menu = NSMenu()
    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let highlightItem = NSMenuItem(title: "", action: #selector(toggleHighlight), keyEquivalent: "")
    private let spotlightItem = NSMenuItem(title: Copy.spotlight, action: #selector(toggleSpotlight), keyEquivalent: "")
    private let updateItem = NSMenuItem(title: "", action: #selector(openReleasePage), keyEquivalent: "")
    private let checkItem = NSMenuItem(title: Copy.checkForUpdates, action: #selector(checkNow), keyEquivalent: "")
    private var updateTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        controls.onShowModeChanged = { [weak self] in self?.applyShowMode() }
        controls.onShortcutChange = { [weak self] code, mods in self?.applyShortcut(code: code, modifiers: mods) ?? false }
        controls.onShortcutDisable = { [weak self] in self?.disableShortcut() }
        controls.onSpotlightShortcutChange = { [weak self] code, mods in self?.applySpotlightShortcut(code: code, modifiers: mods) ?? false }
        controls.onSpotlightShortcutDisable = { [weak self] in self?.disableSpotlightShortcut() }
        // Any preference change refreshes the ring and the menu.
        NotificationCenter.default.addObserver(forName: .preferencesChanged, object: nil, queue: .main) { [weak self] _ in
            self?.highlighter.refresh()
            self?.refreshMenu()
        }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        statusLine.isEnabled = false
        menu.addItem(statusLine)
        updateItem.target = self
        updateItem.isHidden = true
        menu.addItem(updateItem)
        menu.addItem(.separator())
        highlightItem.target = self
        menu.addItem(highlightItem)
        spotlightItem.target = self
        menu.addItem(spotlightItem)
        let copyPresetItem = NSMenuItem(title: Copy.copyPreset, action: #selector(copyPresetLink), keyEquivalent: "")
        copyPresetItem.target = self
        menu.addItem(copyPresetItem)
        menu.addItem(.separator())
        checkItem.target = self
        menu.addItem(checkItem)
        let settingsItem = NSMenuItem(title: Copy.settings, action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        let welcomeItem = NSMenuItem(title: Copy.welcome, action: #selector(openOnboarding), keyEquivalent: "")
        welcomeItem.target = self
        menu.addItem(welcomeItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: Copy.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu

        registerHotKey()
        applyShowMode()
        // First launch shows the welcome steps.
        if !Prefs.onboardingDone { openOnboarding() }
        // One check at launch when it is due, then once a day while the app runs.
        controls.onCheckForUpdates = { [weak self] in self?.checkForUpdates(manual: true) }
        checkForUpdates(manual: false)
        updateTimer = Timer.scheduledTimer(withTimeInterval: AppInfo.updateInterval, repeats: true) { [weak self] _ in
            self?.checkForUpdates(manual: false)
        }
    }

    /// Hotkey mode starts hidden; the hotkey (or menu item) shows it.
    private func applyShowMode() {
        highlighter.refresh()   // picks up the new show mode for the tick
        if Prefs.showMode == .hotkey {
            highlighter.stop()
        } else {
            highlighter.start()
        }
        refreshMenu()
    }

    private func registerHotKey() {
        if Prefs.hotKeyEnabled {
            _ = hotKey.register(keyCode: Prefs.hotKeyCode, modifiers: Prefs.hotKeyModifiers) { [weak self] in
                self?.toggleHighlight()
            }
        } else {
            hotKey.unregister()
        }
        if Prefs.spotlightHotKeyEnabled {
            _ = spotlightHotKey.register(keyCode: Prefs.spotlightHotKeyCode, modifiers: Prefs.spotlightHotKeyModifiers) { [weak self] in
                self?.toggleSpotlight()
            }
        } else {
            spotlightHotKey.unregister()
        }
        refreshMenu()
    }

    /// Saves a new spotlight shortcut if it is allowed, free, and not the same as the ring shortcut.
    private func applySpotlightShortcut(code: UInt32, modifiers: UInt32) -> Bool {
        guard !HotKey.isReserved(keyCode: code, modifiers: modifiers) else { return false }
        if Prefs.hotKeyEnabled && code == Prefs.hotKeyCode && modifiers == Prefs.hotKeyModifiers { return false }
        let accepted = spotlightHotKey.register(keyCode: code, modifiers: modifiers) { [weak self] in self?.toggleSpotlight() }
        guard accepted else {
            registerHotKey()   // restore the previous shortcut
            return false
        }
        Prefs.spotlightHotKeyCode = code
        Prefs.spotlightHotKeyModifiers = modifiers
        Prefs.spotlightHotKeyEnabled = true
        refreshMenu()
        return true
    }

    private func disableSpotlightShortcut() {
        Prefs.spotlightHotKeyEnabled = false
        spotlightHotKey.unregister()
        refreshMenu()
    }

    /// Saves a new shortcut only if it is allowed and the system accepts it; otherwise keeps the old one.
    private func applyShortcut(code: UInt32, modifiers: UInt32) -> Bool {
        guard !HotKey.isReserved(keyCode: code, modifiers: modifiers) else { return false }
        if Prefs.spotlightHotKeyEnabled && code == Prefs.spotlightHotKeyCode && modifiers == Prefs.spotlightHotKeyModifiers { return false }
        let accepted = hotKey.register(keyCode: code, modifiers: modifiers) { [weak self] in self?.toggleHighlight() }
        guard accepted else {
            registerHotKey()   // restore the previous shortcut
            return false
        }
        Prefs.hotKeyCode = code
        Prefs.hotKeyModifiers = modifiers
        Prefs.hotKeyEnabled = true
        refreshMenu()
        return true
    }

    private func disableShortcut() {
        Prefs.hotKeyEnabled = false
        hotKey.unregister()
        refreshMenu()
    }

    /// Keeps the status line, toggle label, shortcut hint, and status icon in step with the state.
    private func refreshMenu() {
        let on = highlighter.isRunning
        let shortcut = HotKey.describe(keyCode: Prefs.hotKeyCode, modifiers: Prefs.hotKeyModifiers)

        statusLine.title = on
            ? "\(Copy.ringOn) · \(Prefs.showMode == .idle ? Copy.whenIdle : Copy.always)"
            : (Prefs.showMode == .hotkey ? "\(Copy.ringHidden) · \(Copy.pressToShow) \(shortcut)" : Copy.ringHidden)

        highlightItem.title = on ? Copy.hideRing : Copy.showRing
        spotlightItem.title = highlighter.isSpotlightOn ? Copy.hideSpotlight : Copy.spotlight
        highlightItem.keyEquivalent = Prefs.hotKeyEnabled ? HotKey.menuKey(for: Prefs.hotKeyCode) : ""
        highlightItem.keyEquivalentModifierMask = HotKey.menuModifiers(Prefs.hotKeyModifiers)
        spotlightItem.keyEquivalent = Prefs.spotlightHotKeyEnabled ? HotKey.menuKey(for: Prefs.spotlightHotKeyCode) : ""
        spotlightItem.keyEquivalentModifierMask = HotKey.menuModifiers(Prefs.spotlightHotKeyModifiers)


        let symbol = on ? "cursorarrow.rays" : "cursorarrow"
        let update = Prefs.availableUpdate
        statusItem?.button?.image = update == nil
            ? NSImage(systemSymbolName: symbol, accessibilityDescription: AppInfo.name)
            : badgedIcon(symbol: symbol)
        statusItem?.button?.toolTip = update.map { "\(AppInfo.name): \(Copy.updateAvailable) \($0)" }
            ?? "\(AppInfo.name): \(on ? Copy.ringOn.lowercased() : Copy.ringHidden.lowercased())"
        if let latest = Prefs.latestVersion, UpdateCheck.isNewer(latest, than: AppInfo.version) {
            updateItem.title = "\(Copy.updateAvailable): \(latest)"
            updateItem.isHidden = false
        } else {
            updateItem.isHidden = true
        }
        AppFont.styleMenu(menu)
    }

    /// The menu bar symbol with a small accent dot in its corner, shown while an update is available.
    private func badgedIcon(symbol: String) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            if let base = NSImage(systemSymbolName: symbol, accessibilityDescription: AppInfo.name)?
                .withSymbolConfiguration(.init(pointSize: 15, weight: .regular)) {
                NSColor.labelColor.set()
                base.draw(in: rect.insetBy(dx: 1, dy: 1))
            }
            let dot = NSRect(x: rect.maxX - 6, y: rect.maxY - 6, width: 6, height: 6)
            UI.accent.setFill()
            NSBezierPath(ovalIn: dot).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    @objc private func checkNow() {
        checkForUpdates(manual: true)
    }

    @objc private func openReleasePage() {
        NSWorkspace.shared.open(AppInfo.releasesPage)
    }

    /// Automatic checks run at most once a day and only when the user has them on. A manual check always runs.
    private func checkForUpdates(manual: Bool) {
        if !manual {
            guard Prefs.checkForUpdates else { return }
            if let last = Prefs.lastUpdateCheck, Date().timeIntervalSince(last) < AppInfo.updateInterval { return }
        }
        UpdateCheck.fetchLatest(current: AppInfo.version) { [weak self] outcome in
            guard let self else { return }
            switch outcome {
            case .newer(let release):
                Prefs.lastUpdateCheck = Date()
                let isNew = Prefs.latestVersion != release.version
                Prefs.latestVersion = release.version
                if manual || isNew { self.announceUpdate(release, manual: manual) }
            case .upToDate:
                Prefs.lastUpdateCheck = Date()
                Prefs.latestVersion = nil
                if manual { self.showInfo(Copy.upToDateTitle, detail: "\(AppInfo.name) \(AppInfo.version) is the newest release.") }
            case .failed:
                if manual { self.showInfo(Copy.updateFailedTitle, detail: Copy.updateFailedDetail) }
            }
            self.refreshMenu()
            NotificationCenter.default.post(name: .preferencesChanged, object: nil)
        }
    }

    /// Tells the user a newer release exists, with a button to open it.
    private func announceUpdate(_ release: UpdateCheck.Release, manual: Bool) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "\(Copy.updateAvailable): \(release.version)"
        alert.informativeText = "\(AppInfo.name) \(release.version) is available. You have \(AppInfo.version)."
        alert.addButton(withTitle: Copy.viewRelease)
        alert.addButton(withTitle: Copy.notNow)
        AppFont.styleAlert(alert)
        if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(release.page) }
    }

    private func showInfo(_ title: String, detail: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        AppFont.styleAlert(alert)
        alert.runModal()
    }

    @objc private func toggleSpotlight() {
        highlighter.toggleSpotlight()
        refreshMenu()
    }

    /// Copies a link that recreates the current colour, size, style and glyph on another Mac.
    @objc private func copyPresetLink() {
        guard let url = PresetLink.current() else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
    }

    /// Opening a preset link asks first, then applies it.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            guard let preset = PresetLink.parse(url) else { continue }
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = Copy.applyPreset
            alert.informativeText = "Style: \(preset.style.rawValue) · Size: \(Int(preset.size)) pt · Glyph: \(preset.glyph.rawValue)"
            alert.addButton(withTitle: Copy.apply)
            alert.addButton(withTitle: Copy.cancel)
            AppFont.styleAlert(alert)
            if alert.runModal() == .alertFirstButtonReturn { PresetLink.apply(preset) }
        }
    }

    @objc private func toggleHighlight() {
        if highlighter.isRunning { highlighter.stop() } else { highlighter.start() }
        refreshMenu()
    }

    @objc private func openOnboarding() {
        NSApp.activate(ignoringOtherApps: true)
        onboarding.showWindow(nil)
        onboarding.window?.makeKeyAndOrderFront(nil)
        restoreHighlightOnClose(onboarding.window)
    }

    private var observedWindows = Set<ObjectIdentifier>()

    /// Re-applies the highlight once a window closes.
    private func restoreHighlightOnClose(_ window: NSWindow?) {
        guard let window, observedWindows.insert(ObjectIdentifier(window)).inserted else { return }
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { [weak self] _ in
            self?.highlighter.refresh()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {}

    @objc private func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        settings.showWindow(nil)
        settings.window?.makeKeyAndOrderFront(nil)
        restoreHighlightOnClose(settings.window)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
