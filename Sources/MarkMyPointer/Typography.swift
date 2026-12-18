import AppKit

/// The single source of truth for text. Every font in the app comes from `AppFont.font`, which reads the
/// typeface the user chose in Settings (Geologica by default). The helpers below re-style existing views
/// when that choice changes: controls, attributed text, pop-up menus and alerts.
enum AppFont {
    static func font(_ size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        guard let family = Prefs.typeface.family else { return NSFont.systemFont(ofSize: size, weight: weight) }
        let descriptor = NSFontDescriptor(fontAttributes: [
            .family: family,
            .traits: [NSFontDescriptor.TraitKey.weight: weight.rawValue],
        ])
        if let custom = NSFont(descriptor: descriptor, size: size), custom.familyName == family {
            return custom
        }
        return NSFont.systemFont(ofSize: size, weight: weight)
    }

    /// The weight a font was drawn at, read from its traits, so a re-style keeps medium and semibold text.
    private static func weight(of font: NSFont) -> NSFont.Weight {
        let traits = font.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
        let value = traits?[.weight] as? CGFloat ?? NSFont.Weight.regular.rawValue
        return NSFont.Weight(rawValue: value)
    }

    /// Re-styles every control, label and attributed string in a view tree with the current typeface,
    /// keeping each one's size and weight.
    static func apply(to view: NSView) {
        if let control = view as? NSControl, let current = control.font {
            control.font = font(current.pointSize, weight: weight(of: current))
        }
        if let text = view as? NSTextField, text.attributedStringValue.length > 0 {
            text.attributedStringValue = restyled(text.attributedStringValue)
        }
        if let popup = view as? NSPopUpButton {
            styleMenu(popup.menu)
        }
        view.subviews.forEach(apply(to:))
    }

    /// Re-styles the font runs inside an attributed string.
    private static func restyled(_ text: NSAttributedString) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: text)
        result.enumerateAttribute(.font, in: NSRange(location: 0, length: result.length)) { value, range, _ in
            guard let old = value as? NSFont else { return }
            result.addAttribute(.font, value: font(old.pointSize, weight: weight(of: old)), range: range)
        }
        return result
    }

    /// Menus and pop-up items ignore control fonts, so each item gets an attributed title.
    static func styleMenu(_ menu: NSMenu?) {
        guard let menu else { return }
        for item in menu.items where !item.isSeparatorItem {
            item.attributedTitle = NSAttributedString(string: item.title, attributes: [.font: font(TypeSize.body)])
        }
    }

    /// Alerts are built from system views, so they get the same typeface before they are shown.
    static func styleAlert(_ alert: NSAlert) {
        guard let root = alert.window.contentView else { return }
        apply(to: root)
    }
}
