import AppKit

extension Notification.Name {
    /// Posted after any preference changes, so every window can refresh its preview.
    static let preferencesChanged = Notification.Name("MarkMyPointer.preferencesChanged")
}

/// Every user-facing preference control, shared by Settings and the welcome steps.
/// Controls write straight to Prefs; nothing is kept in a second copy.
final class PreferenceControls: NSObject {
    var onShowModeChanged: (() -> Void)?
    var onShortcutChange: ((UInt32, UInt32) -> Bool)?
    var onShortcutDisable: (() -> Void)?
    var onRingChanged: (() -> Void)?

    let leftWell = NSColorWell()
    let rightWell = NSColorWell()
    let styleWell = NSColorWell()
    let sizeSlider = NSSlider()
    let widthSlider = NSSlider()
    let opacitySlider = NSSlider()
    let stylePopup = NSPopUpButton()
    let animationPopup = NSPopUpButton()
    let rotationSlider = NSSlider()
    let pulseSlider = NSSlider()
    let reverseSwitch = PillSwitch()
    let glyphPopup = NSPopUpButton()
    let glyphSizeSlider = NSSlider()
    let modePopup = NSPopUpButton()
    let idleSlider = NSSlider()
    let rippleSwitch = PillSwitch()
    let trailSwitch = PillSwitch()
    let shortcutButton = PillButton(title: "", kind: .secondary)
    let spotlightShortcutButton = PillButton(title: "", kind: .secondary)
    let spotlightResetButton = PillButton(title: "Reset", kind: .secondary)
    let hideRingSwitch = PillSwitch()
    /// True while the spotlight shortcut, rather than the ring shortcut, is waiting for keys.
    private var recordingSpotlight = false
    var onSpotlightShortcutChange: ((UInt32, UInt32) -> Bool)?
    var onSpotlightShortcutDisable: (() -> Void)?
    let resetButton = PillButton(title: "Reset", kind: .secondary)
    let loginSwitch = PillSwitch()
    let typefacePopup = NSPopUpButton()
    let updateSwitch = PillSwitch()
    let checkNowButton = PillButton(title: "Check now", kind: .secondary)
    let updateStatus = NSTextField(labelWithString: "")
    var onCheckForUpdates: (() -> Void)?

    private var idleRow: NSView?
    private var recording = false
    private var keyMonitor: Any?
    /// True while controls load values from Prefs, so their actions do not write back.
    private var syncing = false

    override init() {
        super.init()
        configure()
        loadFromPrefs()
    }

    // MARK: - Row builders

    func ringRows() -> [NSView] {
        [
            makeRow("Style", control: stylePopup, caption: "The shape drawn around the pointer."),
            makeRow("Style colour", control: styleWell, caption: "The colour of the Swirl style."),
            makeRow("Animation", control: animationPopup, caption: "Spin or pulse the ring. Off while Reduce Motion is on."),
            makeRow("Click colours", control: colourWells(), caption: "Left colour by default; right colour while the right button is held."),
            makeRow("Size", control: sizeSlider),
            makeRow("Width", control: widthSlider),
            makeRow("Inactive opacity", control: opacitySlider, caption: "The ring fades to this opacity while the pointer is still."),
        ]
    }

    func cursorRows() -> [NSView] {
        [
            makeRow("Pointer glyph", control: glyphPopup, caption: "A shape drawn at the centre of the ring. None keeps the ring clear."),
            makeRow("Glyph size", control: glyphSizeSlider),
        ]
    }

    func motionRows() -> [NSView] {
        [
            makeRow("Rotation speed", control: rotationSlider, caption: "Degrees per second."),
            makeRow("Pulse speed", control: pulseSlider, caption: "Pulses per second."),
            makeRow("Reverse direction", control: reverseSwitch),
        ]
    }

    func visibilityRows() -> [NSView] {
        let idle = makeRow("Idle time", control: idleSlider, caption: "How long the pointer must rest before the ring appears.")
        idleRow = idle
        updateIdleVisibility()
        return [
            makeRow("Show", control: modePopup, caption: "Always, after the pointer rests, or only when you press the shortcut."),
            idle,
            makeRow("Shortcut", control: shortcutControl(), caption: "Shows or hides the ring from any app. Press a new combination with a modifier key. Esc cancels; Delete turns it off."),
            makeRow("Spotlight shortcut", control: spotlightShortcutControl(), caption: "Turns the spotlight on or off from any app. Same keys as the shortcut above."),
            makeRow("Hide ring in spotlight", control: hideRingSwitch, caption: "Hides the ring while the spotlight is on, so only the dimmed screen and its circle show."),
            makeRow("Click ripple", control: rippleSwitch, caption: "A ring expands from the pointer on each click."),
            makeRow("Pointer trail", control: trailSwitch, caption: "A fading tail follows the pointer while the ring is on."),
        ]
    }

    /// Automatic update check, its status, and a button to check now.
    func updateRows() -> [NSView] {
        [
            makeRow("Check for updates", control: updateSwitch, caption: "Checks once a day for a newer version. Nothing about you is sent."),
            makeRow("Latest version", control: updateStatus),
            makeRow("Check now", control: checkNowButton, caption: "Look for a newer release right away."),
        ]
    }

    /// Shows the last check result in plain words.
    func refreshUpdateStatus() {
        if let latest = Prefs.latestVersion, UpdateCheck.isNewer(latest, than: AppInfo.version) {
            updateStatus.stringValue = "\(latest) is available"
        } else if Prefs.lastUpdateCheck != nil {
            updateStatus.stringValue = "Up to date (\(AppInfo.version))"
        } else {
            updateStatus.stringValue = "Not checked yet"
        }
        updateStatus.font = AppFont.font(TypeSize.body, weight: .medium)
        updateStatus.textColor = UI.ink2
    }

    /// The typeface for all text. Shown with the look settings in the welcome steps and in General.
    func fontRows() -> [NSView] {
        [makeRow("Font", control: typefacePopup, caption: "The typeface for all text. Geologica is the default.")]
    }

    func startupRows() -> [NSView] {
        [makeRow("Open at login", control: loginSwitch, caption: "Start MarkMyPointer when you log in. Change it anytime in Login Items.")]
    }

    private func colourWells() -> NSView {
        let stack = NSStackView(views: [leftWell, rightWell])
        stack.spacing = Space.xs
        return stack
    }

    private func spotlightShortcutControl() -> NSView {
        let stack = NSStackView(views: [spotlightShortcutButton, spotlightResetButton])
        stack.spacing = Space.xs
        return stack
    }

    private func shortcutControl() -> NSView {
        let stack = NSStackView(views: [shortcutButton, resetButton])
        stack.spacing = Space.xs
        return stack
    }

    // MARK: - Setup

    private func configure() {
        for well in [leftWell, rightWell, styleWell] {
            well.target = self; well.action = #selector(colourChanged)
            well.widthAnchor.constraint(equalToConstant: Metric.colourWellWidth).isActive = true
        }
        func bounds(_ slider: NSSlider, _ range: ClosedRange<CGFloat>) {
            slider.minValue = Double(range.lowerBound); slider.maxValue = Double(range.upperBound)
        }
        func bounds(_ slider: NSSlider, _ range: ClosedRange<Double>) {
            slider.minValue = range.lowerBound; slider.maxValue = range.upperBound
        }
        bounds(sizeSlider, Limits.size)
        bounds(widthSlider, Limits.width)
        bounds(opacitySlider, Limits.inactiveOpacity)
        bounds(rotationSlider, Limits.rotationSpeed)
        bounds(pulseSlider, Limits.pulseSpeed)
        bounds(glyphSizeSlider, Limits.cursorSize)
        bounds(idleSlider, Limits.idleSeconds)
        for s in [sizeSlider, widthSlider, opacitySlider, rotationSlider, pulseSlider, glyphSizeSlider, idleSlider] {
            s.target = self; s.action = #selector(sliderChanged(_:))
            s.widthAnchor.constraint(equalToConstant: Metric.controlWidth).isActive = true
        }
        for style in RingStyle.allCases { stylePopup.addItem(withTitle: style.title) }
        for anim in RingAnimation.allCases { animationPopup.addItem(withTitle: anim.title) }
        for glyph in CursorGlyph.allCases { glyphPopup.addItem(withTitle: glyph.title) }
        for mode in ShowMode.allCases { modePopup.addItem(withTitle: mode.title) }
        stylePopup.target = self; stylePopup.action = #selector(popupChanged)
        animationPopup.target = self; animationPopup.action = #selector(popupChanged)
        glyphPopup.target = self; glyphPopup.action = #selector(popupChanged)
        modePopup.target = self; modePopup.action = #selector(modeChanged)
        reverseSwitch.target = self; reverseSwitch.action = #selector(reverseToggled)
        rippleSwitch.target = self; rippleSwitch.action = #selector(rippleToggled)
        trailSwitch.target = self; trailSwitch.action = #selector(trailToggled)
        loginSwitch.target = self; loginSwitch.action = #selector(loginToggled)
        typefacePopup.target = self; typefacePopup.action = #selector(typefaceChanged)
        updateSwitch.target = self; updateSwitch.action = #selector(updateToggled)
        checkNowButton.target = self; checkNowButton.action = #selector(checkNow)
        shortcutButton.target = self; shortcutButton.action = #selector(recordShortcut)
        resetButton.target = self; resetButton.action = #selector(resetShortcut)
        spotlightShortcutButton.target = self; spotlightShortcutButton.action = #selector(recordSpotlightShortcut)
        spotlightResetButton.target = self; spotlightResetButton.action = #selector(resetSpotlightShortcut)
        hideRingSwitch.target = self; hideRingSwitch.action = #selector(hideRingToggled)
    }

    /// Loads every control from Prefs without writing anything back.
    func loadFromPrefs() {
        syncing = true
        defer { syncing = false }
        leftWell.color = Prefs.leftColor
        rightWell.color = Prefs.rightColor
        styleWell.color = Prefs.styleColor
        sizeSlider.doubleValue = Double(Prefs.size)
        widthSlider.doubleValue = Double(Prefs.width)
        opacitySlider.doubleValue = Double(Prefs.inactiveOpacity)
        stylePopup.selectItem(at: RingStyle.allCases.firstIndex(of: Prefs.ringStyle) ?? 0)
        animationPopup.selectItem(at: RingAnimation.allCases.firstIndex(of: Prefs.ringAnimation) ?? 0)
        rotationSlider.doubleValue = Prefs.rotationSpeed
        pulseSlider.doubleValue = Prefs.pulseSpeed
        reverseSwitch.isOn = Prefs.reverseRotation
        glyphPopup.selectItem(at: CursorGlyph.allCases.firstIndex(of: Prefs.cursorGlyph) ?? 0)
        glyphSizeSlider.doubleValue = Prefs.cursorSize
        modePopup.selectItem(at: ShowMode.allCases.firstIndex(of: Prefs.showMode) ?? 0)
        idleSlider.doubleValue = Prefs.idleSeconds
        rippleSwitch.isOn = Prefs.clickRipple
        trailSwitch.isOn = Prefs.trailEnabled
        hideRingSwitch.isOn = Prefs.hideRingInSpotlight
        loginSwitch.isOn = LoginItem.isEnabled
        updateSwitch.isOn = Prefs.checkForUpdates
        refreshUpdateStatus()
        typefacePopup.removeAllItems()
        typefacePopup.addItems(withTitles: Typeface.allCases.map(\.title))
        typefacePopup.selectItem(at: Typeface.allCases.firstIndex(of: Prefs.typeface) ?? 0)
        // Pop-up items take their font from the menu, so every pop-up is styled whenever its items are set.
        [stylePopup, animationPopup, glyphPopup, modePopup, typefacePopup].forEach { AppFont.styleMenu($0.menu) }
        refreshShortcutTitle()
        updateIdleVisibility()
    }

    private func updateIdleVisibility() {
        idleRow?.isHidden = Prefs.showMode != .idle
    }

    private func changed(ring: Bool = true) {
        guard !syncing else { return }
        if ring { onRingChanged?() }
        NotificationCenter.default.post(name: .preferencesChanged, object: nil)
    }

    // MARK: - Actions

    /// Colour wells also fire their action when they are set from code, so only real edits are saved.
    @objc private func colourChanged() {
        guard !syncing else { return }
        var edited = false
        if differs(leftWell.color, Prefs.leftColor) { Prefs.leftColor = leftWell.color; edited = true }
        if differs(rightWell.color, Prefs.rightColor) { Prefs.rightColor = rightWell.color; edited = true }
        if differs(styleWell.color, Prefs.styleColor) { Prefs.styleColor = styleWell.color; edited = true }
        if edited { changed() }
    }

    private func differs(_ a: NSColor, _ b: NSColor) -> Bool {
        guard let x = a.usingColorSpace(.sRGB), let y = b.usingColorSpace(.sRGB) else { return true }
        let tolerance: CGFloat = 0.004
        return abs(x.redComponent - y.redComponent) > tolerance
            || abs(x.greenComponent - y.greenComponent) > tolerance
            || abs(x.blueComponent - y.blueComponent) > tolerance
    }

    @objc private func sliderChanged(_ s: NSSlider) {
        guard !syncing else { return }
        switch s {
        case sizeSlider: Prefs.size = CGFloat(s.doubleValue)
        case widthSlider: Prefs.width = CGFloat(s.doubleValue)
        case opacitySlider: Prefs.inactiveOpacity = CGFloat(s.doubleValue)
        case rotationSlider: Prefs.rotationSpeed = s.doubleValue
        case pulseSlider: Prefs.pulseSpeed = s.doubleValue
        case glyphSizeSlider: Prefs.cursorSize = s.doubleValue
        default: Prefs.idleSeconds = s.doubleValue
        }
        changed()
    }

    @objc private func popupChanged() {
        guard !syncing else { return }
        Prefs.ringStyle = RingStyle.allCases[stylePopup.indexOfSelectedItem]
        Prefs.ringAnimation = RingAnimation.allCases[animationPopup.indexOfSelectedItem]
        Prefs.cursorGlyph = CursorGlyph.allCases[glyphPopup.indexOfSelectedItem]
        changed()
    }

    @objc private func modeChanged() {
        guard !syncing else { return }
        Prefs.showMode = ShowMode.allCases[modePopup.indexOfSelectedItem]
        updateIdleVisibility()
        onShowModeChanged?()
        changed(ring: false)
    }

    @objc private func reverseToggled() {
        guard !syncing else { return }
        Prefs.reverseRotation = reverseSwitch.isOn
        changed()
    }

    @objc private func trailToggled() {
        guard !syncing else { return }
        Prefs.trailEnabled = trailSwitch.isOn
        changed(ring: false)
    }

    @objc private func rippleToggled() {
        guard !syncing else { return }
        Prefs.clickRipple = rippleSwitch.isOn
        changed(ring: false)
    }

    @objc private func updateToggled() {
        guard !syncing else { return }
        Prefs.checkForUpdates = updateSwitch.isOn
        changed(ring: false)
    }

    @objc private func checkNow() {
        onCheckForUpdates?()
    }

    @objc private func typefaceChanged() {
        guard !syncing else { return }
        Prefs.typeface = Typeface.allCases[typefacePopup.indexOfSelectedItem]
        changed(ring: false)
    }

    @objc private func loginToggled() {
        guard !syncing else { return }
        do {
            try LoginItem.setEnabled(loginSwitch.isOn)
        } catch {
            loginSwitch.isOn = LoginItem.isEnabled
            let alert = NSAlert(error: error)
            AppFont.styleAlert(alert)
            alert.runModal()
        }
    }

    // MARK: - Shortcut

    private func refreshShortcutTitle() {
        let waiting = "Press a shortcut…"
        shortcutButton.title = recording && !recordingSpotlight ? waiting :
            (Prefs.hotKeyEnabled ? HotKey.describe(keyCode: Prefs.hotKeyCode, modifiers: Prefs.hotKeyModifiers) : "Off")
        shortcutButton.invalidateIntrinsicContentSize()
        spotlightShortcutButton.title = recording && recordingSpotlight ? waiting :
            (Prefs.spotlightHotKeyEnabled ? HotKey.describe(keyCode: Prefs.spotlightHotKeyCode, modifiers: Prefs.spotlightHotKeyModifiers) : "Off")
        spotlightShortcutButton.invalidateIntrinsicContentSize()
    }

    @objc private func resetSpotlightShortcut() {
        stopRecording()
        _ = onSpotlightShortcutChange?(Defaults.spotlightKeyCode, Defaults.spotlightModifiers)
        refreshShortcutTitle()
    }

    @objc private func hideRingToggled() {
        guard !syncing else { return }
        Prefs.hideRingInSpotlight = hideRingSwitch.isOn
        changed(ring: false)
    }

    @objc private func resetShortcut() {
        stopRecording()
        _ = onShortcutChange?(Defaults.hotKeyCode, Defaults.hotKeyModifiers)
        refreshShortcutTitle()
    }

    @objc private func recordShortcut() { startRecording(spotlight: false) }

    @objc private func recordSpotlightShortcut() { startRecording(spotlight: true) }

    private func startRecording(spotlight: Bool) {
        guard !recording else { return }
        recording = true
        recordingSpotlight = spotlight
        refreshShortcutTitle()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self, self.recording else { return e }
            let change = self.recordingSpotlight ? self.onSpotlightShortcutChange : self.onShortcutChange
            switch e.keyCode {
            case 53:                                   // Esc: cancel
                self.stopRecording()
            case 51, 117:                              // Delete: turn the shortcut off
                self.stopRecording()
                if self.recordingSpotlight { self.onSpotlightShortcutDisable?() } else { self.onShortcutDisable?() }
            default:
                let mods = HotKey.carbonModifiers(from: e.modifierFlags)
                guard mods != 0 else { return nil }    // a modifier is required, so plain typing is never captured
                if change?(UInt32(e.keyCode), mods) == true {
                    self.stopRecording()
                } else {
                    NSSound.beep()                     // refused or unavailable: keep recording
                }
            }
            return nil
        }
    }

    private func stopRecording() {
        recording = false
        recordingSpotlight = false
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
        refreshShortcutTitle()
    }
}
