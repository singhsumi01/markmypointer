import AppKit

/// Shareable preset links, for example `markmypointer://preset?color=1559EA&size=50&style=swirl&glyph=dot`.
/// Opening a link only changes settings after the user confirms the summary.
enum PresetLink {
    static let scheme = "markmypointer"
    static let host = "preset"

    struct Preset {
        let colour: NSColor
        let size: CGFloat
        let style: RingStyle
        let glyph: CursorGlyph
    }

    /// Link for the current settings. It includes the colour, size, ring style and glyph only.
    static func current() -> URL? {
        var parts = URLComponents()
        parts.scheme = scheme
        parts.host = host
        let colour = Prefs.leftColor.usingColorSpace(.sRGB) ?? Prefs.leftColor
        parts.queryItems = [
            URLQueryItem(name: "color", value: hex(colour)),
            URLQueryItem(name: "size", value: String(Int(Prefs.size))),
            URLQueryItem(name: "style", value: Prefs.ringStyle.rawValue),
            URLQueryItem(name: "glyph", value: Prefs.cursorGlyph.rawValue),
        ]
        return parts.url
    }

    /// Returns nil unless the link is a preset with a valid colour. Other values fall back to the current setting.
    static func parse(_ url: URL) -> Preset? {
        guard url.scheme == scheme, url.host == host,
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        let values = Dictionary(items.compactMap { item in item.value.map { (item.name, $0) } },
                                uniquingKeysWith: { first, _ in first })
        guard let hexText = values["color"], let colour = colour(fromHex: hexText) else { return nil }
        let size = values["size"].flatMap { Double($0) }.map { clamp(CGFloat($0), Limits.size) } ?? Prefs.size
        let style = values["style"].flatMap { RingStyle(rawValue: $0) } ?? Prefs.ringStyle
        let glyph = values["glyph"].flatMap { CursorGlyph(rawValue: $0) } ?? Prefs.cursorGlyph
        return Preset(colour: colour, size: size, style: style, glyph: glyph)
    }

    static func apply(_ preset: Preset) {
        Prefs.leftColor = preset.colour
        Prefs.size = preset.size
        Prefs.ringStyle = preset.style
        Prefs.cursorGlyph = preset.glyph
        NotificationCenter.default.post(name: .preferencesChanged, object: nil)
    }

    private static func hex(_ colour: NSColor) -> String {
        String(format: "%02X%02X%02X",
               Int(round(colour.redComponent * 255)),
               Int(round(colour.greenComponent * 255)),
               Int(round(colour.blueComponent * 255)))
    }

    private static func colour(fromHex text: String) -> NSColor? {
        guard text.count == 6, text.allSatisfy(\.isHexDigit), let value = UInt32(text, radix: 16) else { return nil }
        return NSColor(srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                       green: CGFloat((value >> 8) & 0xFF) / 255,
                       blue: CGFloat(value & 0xFF) / 255,
                       alpha: 1)
    }
}
