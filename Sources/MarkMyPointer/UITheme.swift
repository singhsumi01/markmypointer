import AppKit

/// MarkMyPointer design system: every colour, space, radius, size and type size lives here.
/// Light and dark values are chosen together so both appearances feel intentional.
enum UI {
    static func hex(_ v: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                blue: CGFloat(v & 0xFF) / 255, alpha: alpha)
    }

    static func dynamic(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { app in
            app.bestMatch(from: [.darkAqua, .vibrantDark]) != nil ? dark : light
        }
    }

    // Colour
    /// Primary brand colour (#1559EA), lifted slightly in dark mode for contrast.
    static let accent = dynamic(light: hex(0x1559EA), dark: hex(0x4D86F5))
    static let ink = dynamic(light: hex(0x0B1020), dark: hex(0xF0F2FA))
    static let ink2 = dynamic(light: hex(0x4B5368), dark: hex(0xAEB4C8))
    static let ink3 = dynamic(light: hex(0x878EA4), dark: hex(0x697093))
    static let canvas = dynamic(light: hex(0xF4F5FA), dark: hex(0x0C0E16))
    static let surface = dynamic(light: .white, dark: hex(0x161A26))
    static let stage = dynamic(light: hex(0xE8EAF5), dark: hex(0x080A11))
    static let hairline = dynamic(light: hex(0x0B1020, 0.08), dark: hex(0xFFFFFF, 0.08))
    static let onAccent = NSColor.white
    static let switchOff = ink3.withAlphaComponent(0.30)

    static var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
}

/// Spacing scale (points).
enum Space {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16
    static let l: CGFloat = 20
    static let xxl: CGFloat = 32
}

/// Corner radii (points).
enum Radius {
    static let small: CGFloat = 6
    static let control: CGFloat = 9
    static let badge: CGFloat = 11
    static let card: CGFloat = 14
}

/// Type scale (points). Weights are applied where the type is used.
/// Typefaces the user can choose. Every family except `system` is bundled in Resources/Fonts.
enum Typeface: String, CaseIterable {
    case geologica, josefin, bricolage, edu, system

    /// Name shown in the Font menu.
    var title: String { family ?? Copy.systemFont }

    /// Family name used to load the bundled font; nil for the system font.
    var family: String? {
        switch self {
        case .geologica: return "Geologica"
        case .josefin: return "Josefin Sans"
        case .bricolage: return "Bricolage Grotesque"
        case .edu: return "Edu AU VIC WA NT Hand"
        case .system: return nil
        }
    }
}

enum TypeSize {
    static let display: CGFloat = 19
    static let headline: CGFloat = 13
    static let body: CGFloat = 13
    static let callout: CGFloat = 12
    static let caption: CGFloat = 11.5
    static let title: CGFloat = 20
    static let label: CGFloat = 11
}

/// Component sizes and layout metrics (points).
enum Metric {
    static let windowWidth: CGFloat = 720
    static let windowHeight: CGFloat = 660
    static let windowMinWidth: CGFloat = 640
    static let sidebarWidth: CGFloat = 200
    static let navRowHeight: CGFloat = 34
    static let sidebarCaptionWidth: CGFloat = 168
    static let windowMinHeight: CGFloat = 520
    static let contentInset: CGFloat = 24
    static let cardInsetX: CGFloat = 18
    static let cardInsetY: CGFloat = 16
    static let rowSpacing: CGFloat = 14
    static let captionSpacing: CGFloat = 5
    static let sectionSpacing: CGFloat = 26
    static let switchWidth: CGFloat = 40
    static let switchHeight: CGFloat = 24
    static let buttonHeight: CGFloat = 30
    static let buttonInsetX: CGFloat = 18
    static let badgeSize: CGFloat = 44
    static let badgeGlyphRatio: CGFloat = 0.6    // symbol size as a share of the badge
    static let previewHeight: CGFloat = 170
    static let controlWidth: CGFloat = 200
    /// Right-hand column that every row control sits in, so controls share one right edge.
    static let controlColumnWidth: CGFloat = 220
    static let captionWidth: CGFloat = 420
    static let colourWellWidth: CGFloat = 44
    static let hairlineWidth: CGFloat = 1
    static let dotGrid: CGFloat = 16
    static let dotSize: CGFloat = 1.6
    static let previewRingFraction: CGFloat = 0.6
}

/// Motion timing (seconds).
enum Timing {
    static let pageTransitionSeconds: TimeInterval = 0.28
}
