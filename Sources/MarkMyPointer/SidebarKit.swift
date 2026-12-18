import AppKit

/// The sidebar look shared by Settings and the welcome window: identity at the top, a column of navigation entries,
/// a page heading, and a scroll page of cards. Keep the look in one place so both windows always match.
enum SidebarKit {
    /// Sidebar column: identity, navigation, a flexible gap, then anything pinned to the bottom.
    static func sidebar(navItems: [NavItem], bottom: NSView) -> NSStackView {
        let nav = NSStackView(views: navItems)
        nav.orientation = .vertical
        nav.alignment = .leading
        nav.spacing = Space.xxs
        for item in navItems {
            item.widthAnchor.constraint(equalTo: nav.widthAnchor).isActive = true
        }
        let sidebar = NSStackView(views: [header(), nav, NSView(), bottom])
        sidebar.orientation = .vertical
        sidebar.alignment = .leading
        sidebar.spacing = Space.l
        sidebar.edgeInsets = NSEdgeInsets(top: Space.l, left: Space.l, bottom: Space.m, right: Space.l)
        sidebar.wantsLayer = true
        sidebar.layer?.backgroundColor = UI.surface.cgColor
        sidebar.widthAnchor.constraint(equalToConstant: Metric.sidebarWidth).isActive = true
        sidebar.setContentHuggingPriority(.required, for: .horizontal)
        nav.widthAnchor.constraint(equalTo: sidebar.widthAnchor, constant: -Space.l * 2).isActive = true
        bottom.widthAnchor.constraint(equalTo: nav.widthAnchor).isActive = true
        return sidebar
    }

    /// The hairline between the sidebar and the page.
    static func divider() -> NSView {
        let divider = NSView()
        divider.wantsLayer = true
        divider.layer?.backgroundColor = UI.hairline.cgColor
        divider.widthAnchor.constraint(equalToConstant: Metric.hairlineWidth).isActive = true
        return divider
    }

    static func stack(_ rows: [NSView]) -> NSStackView {
        let s = NSStackView(views: rows)
        s.orientation = .vertical
        s.alignment = .leading
        s.spacing = Metric.rowSpacing
        return s
    }

    static func header() -> NSView {
        let title = NSTextField(labelWithString: AppInfo.name)
        title.font = AppFont.font(TypeSize.headline, weight: .bold)
        title.textColor = UI.ink

        let by = NSMutableAttributedString(string: "by ", attributes: [.font: AppFont.font(TypeSize.callout), .foregroundColor: UI.ink2])
        by.append(NSAttributedString(string: AppInfo.company, attributes: [.font: AppFont.font(TypeSize.callout, weight: .medium), .foregroundColor: UI.accent]))
        let company = NSTextField(labelWithString: "")
        company.attributedStringValue = by

        let caption = NSTextField(wrappingLabelWithString: Copy.sidebarTagline)
        caption.font = AppFont.font(TypeSize.caption)
        caption.textColor = UI.ink3
        caption.preferredMaxLayoutWidth = Metric.sidebarCaptionWidth

        let text = NSStackView(views: [title, company])
        text.orientation = .vertical
        text.alignment = .leading
        text.spacing = Space.xxs

        let header = NSStackView(views: [makeBadge(symbol: "cursorarrow.rays"), text])
        header.orientation = .vertical
        header.alignment = .leading
        header.spacing = Space.s
        header.addArrangedSubview(caption)
        return header
}


static func pageHeading(_ text: String) -> NSTextField {
    let label = NSTextField(labelWithString: text)
    label.font = AppFont.font(TypeSize.title, weight: .bold)
    label.textColor = UI.ink
    return label
}


static func pageScroll(sections: [NSView]) -> NSScrollView {
    let column = NSStackView(views: sections)
    column.orientation = .vertical
    column.alignment = .leading
    column.spacing = Space.xs
    column.edgeInsets = NSEdgeInsets(top: Space.s, left: Metric.contentInset, bottom: Space.xxl, right: Metric.contentInset)
    column.translatesAutoresizingMaskIntoConstraints = false
    column.setCustomSpacing(Metric.sectionSpacing, after: sections.last!)
    for view in sections {
        view.widthAnchor.constraint(equalTo: column.widthAnchor, constant: -Metric.contentInset * 2).isActive = true
    }

    let scroll = NSScrollView()
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.drawsBackground = false
    let document = FlippedView()
    document.translatesAutoresizingMaskIntoConstraints = false
    document.addSubview(column)
    NSLayoutConstraint.activate([
        column.topAnchor.constraint(equalTo: document.topAnchor),
        column.leadingAnchor.constraint(equalTo: document.leadingAnchor),
        column.trailingAnchor.constraint(equalTo: document.trailingAnchor),
        column.bottomAnchor.constraint(equalTo: document.bottomAnchor),
    ])
    scroll.documentView = document
    document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor).isActive = true
    return scroll
}


}

/// Button cell that keeps the highlight and its content inside an inner margin, so nothing touches the edge.
final class InsetButtonCell: NSButtonCell {
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        super.drawingRect(forBounds: rect).insetBy(dx: Space.s, dy: 0)
    }
}

final class NavItem: NSButton {
    var isChosen = false { didSet { refreshLook() } }

    init(title: String, symbol: String) {
        super.init(frame: .zero)
        cell = InsetButtonCell()
        self.title = title
        image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        imagePosition = .imageLeading
        isBordered = false
        bezelStyle = .regularSquare
        alignment = .left
        font = AppFont.font(TypeSize.body, weight: .medium)
        wantsLayer = true
        layer?.cornerRadius = Radius.control
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: Metric.navRowHeight).isActive = true
        refreshLook()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func refreshLook() {
        contentTintColor = isChosen ? UI.accent : UI.ink2
        layer?.backgroundColor = isChosen ? UI.accent.withAlphaComponent(0.12).cgColor : NSColor.clear.cgColor
    }
}
