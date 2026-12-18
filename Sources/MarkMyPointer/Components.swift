import AppKit

/// Pill-shaped on/off switch drawn in the accent colour.
final class PillSwitch: NSControl {
    var isOn = false { didSet { needsDisplay = true } }

    private let inset: CGFloat = 2

    override var intrinsicContentSize: NSSize { NSSize(width: Metric.switchWidth, height: Metric.switchHeight) }
    override var acceptsFirstResponder: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let radius = bounds.height / 2
        let track = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        (isOn ? UI.accent : UI.switchOff).setFill()
        track.fill()
        let d = bounds.height - inset * 2
        let x = isOn ? bounds.maxX - d - inset : inset
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
        shadow.shadowBlurRadius = 2
        shadow.shadowOffset = NSSize(width: 0, height: -0.5)
        shadow.set()
        UI.onAccent.setFill()
        NSBezierPath(ovalIn: NSRect(x: x, y: inset, width: d, height: d)).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    override func mouseDown(with event: NSEvent) {
        isOn.toggle()
        _ = sendAction(action, to: target)
    }

    override func accessibilityRole() -> NSAccessibility.Role? { .checkBox }
    override func accessibilityValue() -> Any? { isOn ? 1 : 0 }
}

/// Rounded button: filled accent (primary) or outlined surface (secondary).
final class PillButton: NSButton {
    enum Kind { case primary, secondary }

    convenience init(title: String, kind: Kind) {
        self.init(frame: .zero)
        self.title = title
        self.kind = kind
        isBordered = false
        bezelStyle = .regularSquare
        setButtonType(.momentaryChange)
        font = AppFont.font(TypeSize.body, weight: .semibold)
    }

    var kind: Kind = .secondary { didSet { needsDisplay = true; invalidateIntrinsicContentSize() } }

    private var labelAttributes: [NSAttributedString.Key: Any] {
        [.font: AppFont.font(TypeSize.body, weight: .semibold),
         .foregroundColor: kind == .primary ? UI.onAccent : UI.ink]
    }

    override var intrinsicContentSize: NSSize {
        let size = NSAttributedString(string: title, attributes: labelAttributes).size()
        return NSSize(width: ceil(size.width) + Metric.buttonInsetX * 2, height: Metric.buttonHeight)
    }

    override func draw(_ dirtyRect: NSRect) {
        let inset = Metric.hairlineWidth / 2
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: inset, dy: inset),
                                xRadius: Radius.control, yRadius: Radius.control)
        switch kind {
        case .primary:
            UI.accent.withAlphaComponent(isHighlighted ? 0.82 : 1).setFill()
            path.fill()
        case .secondary:
            UI.surface.setFill()
            path.fill()
            UI.hairline.setStroke()
            path.lineWidth = Metric.hairlineWidth
            path.stroke()
        }
        let text = NSAttributedString(string: title, attributes: labelAttributes)
        let size = text.size()
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
    }
}

/// Text-only button for low-emphasis actions such as Skip. It sizes itself with padding, so descenders are never clipped.
final class GhostButton: NSButton {
    convenience init(title: String) {
        self.init(frame: .zero)
        self.title = title
        isBordered = false
        bezelStyle = .regularSquare
        setButtonType(.momentaryChange)
    }

    private var labelAttributes: [NSAttributedString.Key: Any] {
        [.font: AppFont.font(TypeSize.callout, weight: .medium),
         .foregroundColor: isHighlighted ? UI.ink : UI.ink2]
    }

    override var intrinsicContentSize: NSSize {
        let size = NSAttributedString(string: title, attributes: labelAttributes).size()
        return NSSize(width: ceil(size.width) + Metric.buttonInsetX, height: Metric.buttonHeight)
    }

    override func draw(_ dirtyRect: NSRect) {
        let text = NSAttributedString(string: title, attributes: labelAttributes)
        let size = text.size()
        // Centre by the line box, not the glyph bounds, so descenders stay inside the button.
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
    }
}

/// Small uppercase label used above each card.
func sectionTitle(_ text: String) -> NSTextField {
    let t = NSTextField(labelWithString: text.uppercased())
    t.font = AppFont.font(TypeSize.label, weight: .semibold)
    t.textColor = UI.ink3
    return t
}

/// Rounded surface with a hairline border. Pins its content inside fixed insets, so its height follows the content.
final class CardView: NSView {
    init(content: NSView) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = Radius.card
        layer?.borderWidth = Metric.hairlineWidth
        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: Metric.cardInsetY),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Metric.cardInsetY),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Metric.cardInsetX),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Metric.cardInsetX),
        ])
        // Rows take the card's width, so their wrapping captions get a real height.
        if let stack = content as? NSStackView {
            for row in stack.arrangedSubviews {
                row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            }
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        layer?.backgroundColor = UI.surface.cgColor
        layer?.borderColor = UI.hairline.cgColor
    }
    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

/// Card: grouped block of rows.
func makeCard(_ content: NSView) -> NSView {
    CardView(content: content)
}

/// One labelled row: title and control on a line, caption beneath.
func makeRow(_ title: String, control: NSView, caption text: String? = nil) -> NSView {
    let label = NSTextField(labelWithString: title)
    label.font = AppFont.font(TypeSize.headline, weight: .medium)
    label.textColor = UI.ink
    label.setContentHuggingPriority(.required, for: .horizontal)
    // The gap between title and controls stretches; every control sits in one fixed-width column on the right.
    let gap = NSView()
    gap.setContentHuggingPriority(.defaultLow, for: .horizontal)
    if control is NSPopUpButton {
        control.widthAnchor.constraint(equalToConstant: Metric.controlWidth).isActive = true
    }
    let pad = NSView()
    pad.setContentHuggingPriority(.defaultLow, for: .horizontal)
    let column = NSStackView(views: [pad, control])
    column.orientation = .horizontal
    column.alignment = .centerY
    column.setContentHuggingPriority(.required, for: .horizontal)
    column.widthAnchor.constraint(equalToConstant: Metric.controlColumnWidth).isActive = true
    let top = NSStackView(views: [label, gap, column])
    top.orientation = .horizontal
    top.spacing = Space.s

    var views: [NSView] = [top]
    if let text {
        let c = NSTextField(wrappingLabelWithString: text)
        c.font = AppFont.font(TypeSize.caption)
        c.textColor = UI.ink2
        c.preferredMaxLayoutWidth = Metric.captionWidth
        views.append(c)
    }
    let v = NSStackView(views: views)
    v.orientation = .vertical
    v.alignment = .leading
    v.spacing = Metric.captionSpacing
    top.widthAnchor.constraint(equalTo: v.widthAnchor).isActive = true
    return v
}

/// Icon badge: an accent square with a centred SF Symbol.
func makeBadge(symbol: String, size: CGFloat = Metric.badgeSize) -> NSView {
    let badge = NSView()
    badge.wantsLayer = true
    badge.layer?.cornerRadius = Radius.badge
    badge.layer?.backgroundColor = UI.accent.cgColor
    badge.translatesAutoresizingMaskIntoConstraints = false
    // Symbol configured for the badge size, so it is drawn crisply at the right weight, not stretched.
    let config = NSImage.SymbolConfiguration(pointSize: size * Metric.badgeGlyphRatio, weight: .semibold)
    let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(config)
    let glyph = NSImageView(image: image ?? NSImage())
    glyph.imageScaling = .scaleProportionallyUpOrDown
    glyph.contentTintColor = UI.onAccent
    glyph.translatesAutoresizingMaskIntoConstraints = false
    badge.addSubview(glyph)
    NSLayoutConstraint.activate([
        badge.widthAnchor.constraint(equalToConstant: size),
        badge.heightAnchor.constraint(equalToConstant: size),
        glyph.centerXAnchor.constraint(equalTo: badge.centerXAnchor),
        glyph.centerYAnchor.constraint(equalTo: badge.centerYAnchor),
        glyph.widthAnchor.constraint(equalToConstant: size * Metric.badgeGlyphRatio),
        glyph.heightAnchor.constraint(equalToConstant: size * Metric.badgeGlyphRatio),
    ])
    return badge
}
