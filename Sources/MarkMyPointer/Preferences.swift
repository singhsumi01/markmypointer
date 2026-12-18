import AppKit

/// Valid ranges for every numeric setting. Stored values outside these are clamped on read, and the
/// sliders use the same bounds, so a damaged or hand-edited preference can never break the window.
enum Limits {
    static let size: ClosedRange<CGFloat> = 20...120
    static let width: ClosedRange<CGFloat> = 1...12
    static let inactiveOpacity: ClosedRange<CGFloat> = 0.05...1
    static let rotationSpeed: ClosedRange<Double> = 10...720
    static let pulseSpeed: ClosedRange<Double> = 0.2...3
    static let idleSeconds: ClosedRange<Double> = 0.5...10
    static let cursorSize: ClosedRange<Double> = 8...40
    static let virtualKeyCode: ClosedRange<UInt32> = 0...127
}

/// Default values for every setting, in one place. Changing a default here changes it everywhere.
enum Defaults {
    static let leftColor = NSColor(calibratedRed: 0.66, green: 0.10, blue: 0.14, alpha: 1)
    static let rightColor = NSColor(calibratedRed: 0.20, green: 0.30, blue: 0.95, alpha: 1)
    static let size: CGFloat = 50
    static let width: CGFloat = 2.5
    static let inactiveOpacity: CGFloat = 0.9
    static let rotationSpeed: Double = 120
    static let pulseSpeed: Double = 0.8
    static let hotKeyCode: UInt32 = 4                       // H
    static let hotKeyModifiers: UInt32 = 0x1000 | 0x0800   // control + option
    static let spotlightKeyCode: UInt32 = 1                 // S
    static let spotlightModifiers: UInt32 = 0x1000 | 0x0800 // control + option
    static let idleSeconds: Double = 2
    static let cursorSize: Double = 16
    static let ringStyle: RingStyle = .swirl
    static let typeface: Typeface = .geologica
    static let ringAnimation: RingAnimation = .rotate
    /// Built-in colour of the Swirl style: the primary blue, #1559EA.
    static let styleColor = UI.hex(0x1559EA)
}

/// Persisted settings (UserDefaults), matching the original's Appearance tab.
/// Keeps a value inside its valid range.
func clamp<T: Comparable>(_ value: T, _ range: ClosedRange<T>) -> T {
    min(max(value, range.lowerBound), range.upperBound)
}

enum Prefs {
    private static let d = UserDefaults.standard

    static var leftColor: NSColor {
        get { color(for: "leftColor") ?? Defaults.leftColor }
        set { setColor(newValue, for: "leftColor") }
    }
    /// Colour of the Swirl style.
    static var styleColor: NSColor {
        get { color(for: "styleColor") ?? Defaults.styleColor }
        set { setColor(newValue, for: "styleColor") }
    }
    static var rightColor: NSColor {
        get { color(for: "rightColor") ?? Defaults.rightColor }
        set { setColor(newValue, for: "rightColor") }
    }
    /// Ring diameter in points.
    static var size: CGFloat {
        get { d.object(forKey: "size") == nil ? Defaults.size : clamp(CGFloat(d.double(forKey: "size")), Limits.size) }
        set { d.set(Double(newValue), forKey: "size") }
    }
    /// Ring stroke width in points.
    static var width: CGFloat {
        get { d.object(forKey: "width") == nil ? Defaults.width : clamp(CGFloat(d.double(forKey: "width")), Limits.width) }
        set { d.set(Double(newValue), forKey: "width") }
    }
    /// Ring opacity once the pointer has been still for a moment.
    static var inactiveOpacity: CGFloat {
        get { d.object(forKey: "inactiveOpacity") == nil ? Defaults.inactiveOpacity : clamp(CGFloat(d.double(forKey: "inactiveOpacity")), Limits.inactiveOpacity) }
        set { d.set(Double(newValue), forKey: "inactiveOpacity") }
    }
    static var ringStyle: RingStyle {
        get { RingStyle(rawValue: d.string(forKey: "ringStyle") ?? "") ?? Defaults.ringStyle }
        set { d.set(newValue.rawValue, forKey: "ringStyle") }
    }
    static var ringAnimation: RingAnimation {
        get { RingAnimation(rawValue: d.string(forKey: "ringAnimation") ?? "") ?? Defaults.ringAnimation }
        set { d.set(newValue.rawValue, forKey: "ringAnimation") }
    }
    /// Rotation speed in degrees per second.
    static var rotationSpeed: Double {
        get { d.object(forKey: "rotationSpeed") == nil ? Defaults.rotationSpeed : clamp(d.double(forKey: "rotationSpeed"), Limits.rotationSpeed) }
        set { d.set(newValue, forKey: "rotationSpeed") }
    }
    /// Pulse cycles per second.
    static var pulseSpeed: Double {
        get { d.object(forKey: "pulseSpeed") == nil ? Defaults.pulseSpeed : clamp(d.double(forKey: "pulseSpeed"), Limits.pulseSpeed) }
        set { d.set(newValue, forKey: "pulseSpeed") }
    }
    static var reverseRotation: Bool {
        get { d.bool(forKey: "reverseRotation") }
        set { d.set(newValue, forKey: "reverseRotation") }
    }
    /// Global shortcut that shows or hides the highlight: Carbon key code + modifiers. Default ⌃⌥H.
    static var hotKeyCode: UInt32 {
        get { d.object(forKey: "hotKeyCode") == nil ? Defaults.hotKeyCode : clamp(UInt32(clamping: d.integer(forKey: "hotKeyCode")), Limits.virtualKeyCode) }
        set { d.set(Int(newValue), forKey: "hotKeyCode") }
    }
    static var hotKeyModifiers: UInt32 {
        get { d.object(forKey: "hotKeyModifiers") == nil ? Defaults.hotKeyModifiers : UInt32(clamping: d.integer(forKey: "hotKeyModifiers")) }
        set { d.set(Int(newValue), forKey: "hotKeyModifiers") }
    }
    /// Global shortcut that turns the spotlight on or off. Default ⌃⌥S.
    static var spotlightHotKeyCode: UInt32 {
        get { d.object(forKey: "spotlightHotKeyCode") == nil ? Defaults.spotlightKeyCode : clamp(UInt32(clamping: d.integer(forKey: "spotlightHotKeyCode")), Limits.virtualKeyCode) }
        set { d.set(Int(newValue), forKey: "spotlightHotKeyCode") }
    }
    static var spotlightHotKeyModifiers: UInt32 {
        get { d.object(forKey: "spotlightHotKeyModifiers") == nil ? Defaults.spotlightModifiers : UInt32(clamping: d.integer(forKey: "spotlightHotKeyModifiers")) }
        set { d.set(Int(newValue), forKey: "spotlightHotKeyModifiers") }
    }
    static var spotlightHotKeyEnabled: Bool {
        get { d.object(forKey: "spotlightHotKeyEnabled") == nil ? true : d.bool(forKey: "spotlightHotKeyEnabled") }
        set { d.set(newValue, forKey: "spotlightHotKeyEnabled") }
    }
    /// Hides the ring while the spotlight is on, so only the dimmed screen and its circle show.
    static var hideRingInSpotlight: Bool {
        get { d.bool(forKey: "hideRingInSpotlight") }
        set { d.set(newValue, forKey: "hideRingInSpotlight") }
    }
    /// False when the user has turned the global shortcut off.
    static var hotKeyEnabled: Bool {
        get { d.object(forKey: "hotKeyEnabled") == nil ? true : d.bool(forKey: "hotKeyEnabled") }
        set { d.set(newValue, forKey: "hotKeyEnabled") }
    }
    /// Fading tail that follows the pointer while the ring is on.
    static var trailEnabled: Bool {
        get { d.bool(forKey: "trailEnabled") }
        set { d.set(newValue, forKey: "trailEnabled") }
    }
    static var clickRipple: Bool {
        get { d.object(forKey: "clickRipple") == nil ? true : d.bool(forKey: "clickRipple") }
        set { d.set(newValue, forKey: "clickRipple") }
    }
    static var showMode: ShowMode {
        get { ShowMode(rawValue: d.string(forKey: "showMode") ?? "") ?? .always }
        set { d.set(newValue.rawValue, forKey: "showMode") }
    }
    /// Seconds the pointer must stay still before the ring appears in idle mode.
    static var idleSeconds: Double {
        get { d.object(forKey: "idleSeconds") == nil ? Defaults.idleSeconds : clamp(d.double(forKey: "idleSeconds"), Limits.idleSeconds) }
        set { d.set(newValue, forKey: "idleSeconds") }
    }
    /// Typeface for all text in the app.
    static var typeface: Typeface {
        get { Typeface(rawValue: d.string(forKey: "typeface") ?? "") ?? Defaults.typeface }
        set { d.set(newValue.rawValue, forKey: "typeface") }
    }
    /// Checks GitHub for a newer release once a day. On by default; the user can turn it off.
    static var checkForUpdates: Bool {
        get { d.object(forKey: "checkForUpdates") == nil ? true : d.bool(forKey: "checkForUpdates") }
        set { d.set(newValue, forKey: "checkForUpdates") }
    }
    /// The newest version found, when it is newer than the running app; nil otherwise.
    static var availableUpdate: String? {
        guard let latest = latestVersion, UpdateCheck.isNewer(latest, than: AppInfo.version) else { return nil }
        return latest
    }
    /// When the last check ran, and the newest version it found.
    static var lastUpdateCheck: Date? {
        get { d.object(forKey: "lastUpdateCheck") as? Date }
        set { d.set(newValue, forKey: "lastUpdateCheck") }
    }
    static var latestVersion: String? {
        get { d.string(forKey: "latestVersion") }
        set { d.set(newValue, forKey: "latestVersion") }
    }
    /// True once the first-run onboarding has been completed or skipped.
    static var onboardingDone: Bool {
        get { d.bool(forKey: "onboardingDone") }
        set { d.set(newValue, forKey: "onboardingDone") }
    }
    /// Shape drawn at the pointer, inside the ring.
    static var cursorGlyph: CursorGlyph {
        get { CursorGlyph(rawValue: d.string(forKey: "cursorGlyph") ?? "") ?? .none }
        set { d.set(newValue.rawValue, forKey: "cursorGlyph") }
    }
    /// Size of the pointer glyph in points.
    static var cursorSize: Double {
        get { d.object(forKey: "cursorSize") == nil ? Defaults.cursorSize : clamp(d.double(forKey: "cursorSize"), Limits.cursorSize) }
        set { d.set(newValue, forKey: "cursorSize") }
    }

    private static func color(for key: String) -> NSColor? {
        guard let data = d.data(forKey: key) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: data)
    }
    private static func setColor(_ c: NSColor, for key: String) {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: c, requiringSecureCoding: true) {
            d.set(data, forKey: key)
        }
    }
}
