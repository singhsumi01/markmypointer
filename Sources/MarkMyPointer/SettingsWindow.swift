import AppKit

/// Settings with a sidebar: navigation on the left, the chosen page's options on the right.
/// Controls come from the shared PreferenceControls.
final class SettingsWindowController: NSWindowController {
    private let controls: PreferenceControls
    /// One live preview on each appearance page; all of them refresh together.
    private var previews: [RingPreview] = []
    private var scrolls: [NSScrollView] = []
    private var navItems: [NavItem] = []
    /// Shown at the top of General while a newer release is known.
    private var updateBanner = NSStackView()
    private let updateBannerTitle = NSTextField(labelWithString: Copy.updateAvailable)
    private let updateBannerText = NSTextField(wrappingLabelWithString: "")
    private let viewReleaseButton = PillButton(title: Copy.viewRelease, kind: .primary)
    private let websiteButton = PillButton(title: AppInfo.websiteLabel, kind: .secondary)

    init(controls: PreferenceControls) {
        self.controls = controls
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Metric.windowWidth, height: Metric.windowHeight),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = AppInfo.name
        w.titlebarAppearsTransparent = true
        w.backgroundColor = UI.canvas
        w.minSize = NSSize(width: Metric.windowMinWidth, height: Metric.windowMinHeight)
        w.center()
        super.init(window: w)
        w.contentView = buildContent()
        // Content is sized by frames inside a scroll view, so set the window size explicitly.
        w.setContentSize(NSSize(width: Metric.windowWidth, height: Metric.windowHeight))
        NotificationCenter.default.addObserver(self, selector: #selector(refreshPreview),
                                               name: .preferencesChanged, object: nil)
        refreshPreview()
    }
    required init?(coder: NSCoder) { fatalError() }

    override func showWindow(_ sender: Any?) {
        controls.loadFromPrefs()
        super.showWindow(sender)
        scrollToTop()
    }

    /// Opens each tab at the top, not wherever the last scroll ended.
    private func scrollToTop() {
        for scroll in scrolls {
            scroll.contentView.scroll(to: .zero)
            scroll.reflectScrolledClipView(scroll.contentView)
        }
    }

    @objc private func refreshPreview() {
        for preview in previews { preview.refresh(color: Prefs.leftColor) }
        refreshUpdateBanner()
        if let root = window?.contentView { AppFont.apply(to: root) }
    }

    // MARK: - Layout

    /// Sidebar navigation on the left; the chosen page's settings on the right.
    private func buildContent() -> NSView {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: Metric.windowWidth, height: Metric.windowHeight))
        root.wantsLayer = true

        // Each page: its sidebar title, symbol, and its content. Appearance pages show a live preview.
        websiteButton.target = self; websiteButton.action = #selector(openWebsite)
        let pages: [(title: String, symbol: String, content: [NSView])] = [
            (Copy.navRing, "circle.dashed", appearancePage(title: Copy.navRing, cards: [makeCard(SidebarKit.stack(controls.ringRows()))])),
            (Copy.navCursor, "cursorarrow", appearancePage(title: Copy.navCursor, cards: [makeCard(SidebarKit.stack(controls.cursorRows()))])),
            (Copy.navMotion, "arrow.triangle.2.circlepath", appearancePage(title: Copy.navMotion, cards: [makeCard(SidebarKit.stack(controls.motionRows()))])),
            (Copy.navWhen, "clock", [SidebarKit.pageHeading(Copy.navWhen), makeCard(SidebarKit.stack(controls.visibilityRows()))]),
            (Copy.navGeneral, "gearshape", [SidebarKit.pageHeading(Copy.navGeneral), makeCard(SidebarKit.stack(controls.fontRows() + controls.startupRows() + controls.updateRows()))]),
            (Copy.navAbout, "info.circle", [SidebarKit.pageHeading(Copy.navAbout), makeCard(SidebarKit.stack([
                makeRow("Version", control: versionLabel(), caption: AppInfo.copyright),
                makeRow("Developed by", control: companyLabel()),
                makeRow("Website", control: websiteButton, caption: "Product updates, support and more from \(AppInfo.company)."),
            ]))]),
        ]
        scrolls = pages.map { SidebarKit.pageScroll(sections: $0.content) }

        // Sidebar: identity, then one entry per page.
        navItems = pages.map { NavItem(title: $0.title, symbol: $0.symbol) }
        for (index, item) in navItems.enumerated() {
            item.tag = index
            item.target = self
            item.action = #selector(selectPage(_:))
        }
        navItems.first?.isChosen = true

        let sidebar = SidebarKit.sidebar(navItems: navItems, bottom: updateBannerView())
        let divider = SidebarKit.divider()

        // Pages: only the chosen one is visible.
        let content = NSView()
        for (index, page) in scrolls.enumerated() {
            page.isHidden = index != 0
            content.addSubview(page)
            page.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                page.topAnchor.constraint(equalTo: content.topAnchor),
                page.bottomAnchor.constraint(equalTo: content.bottomAnchor),
                page.leadingAnchor.constraint(equalTo: content.leadingAnchor),
                page.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            ])
        }
        content.setContentHuggingPriority(.defaultLow, for: .horizontal)
        content.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let split = NSStackView(views: [sidebar, divider, content])
        split.orientation = .horizontal
        split.alignment = .top
        split.distribution = .fill
        split.spacing = 0
        split.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(split)
        NSLayoutConstraint.activate([
            split.topAnchor.constraint(equalTo: root.topAnchor),
            split.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            split.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            split.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            sidebar.heightAnchor.constraint(equalTo: split.heightAnchor),
            content.heightAnchor.constraint(equalTo: split.heightAnchor),
        ])

        AppFont.apply(to: root)
        return root
    }

    /// Banner telling the user a newer release exists, with a button to open it.
    private func updateBannerView() -> NSView {
        updateBannerText.font = AppFont.font(TypeSize.callout, weight: .medium)
        updateBannerText.textColor = UI.ink
        updateBannerText.preferredMaxLayoutWidth = Metric.sidebarCaptionWidth
        viewReleaseButton.target = self
        viewReleaseButton.action = #selector(openRelease)
        // Sits at the bottom of the sidebar, so it is visible on every page.
        let banner = NSStackView(views: [updateBannerTitle, updateBannerText, viewReleaseButton])
        banner.orientation = .vertical
        banner.alignment = .leading
        banner.spacing = Space.xs
        banner.edgeInsets = NSEdgeInsets(top: Space.s, left: Space.s, bottom: Space.s, right: Space.s)
        banner.wantsLayer = true
        banner.layer?.backgroundColor = UI.accent.withAlphaComponent(0.12).cgColor
        banner.layer?.cornerRadius = Radius.card
        updateBanner = banner
        refreshUpdateBanner()
        return banner
    }

    /// Shows the banner only while a newer release is known.
    private func refreshUpdateBanner() {
        guard let latest = Prefs.availableUpdate else {
            updateBanner.isHidden = true
            return
        }
        updateBanner.isHidden = false
        updateBannerTitle.font = AppFont.font(TypeSize.callout, weight: .bold)
        updateBannerTitle.textColor = UI.accent
        updateBannerText.stringValue = "Version \(latest) is available. You have \(AppInfo.version)."
    }

    @objc private func openRelease() {
        NSWorkspace.shared.open(AppInfo.releasesPage)
    }

    /// Page heading shown at the top of each page.
    /// An appearance page: its heading, a live preview, then its cards.
    private func appearancePage(title: String, cards: [NSView]) -> [NSView] {
        let preview = RingPreview(frame: .zero)
        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.heightAnchor.constraint(equalToConstant: Metric.previewHeight).isActive = true
        previews.append(preview)
        return [SidebarKit.pageHeading(title), preview] + cards
    }

    /// Shows the page for the sidebar entry that was clicked.
    @objc private func selectPage(_ sender: NavItem) {
        for (index, item) in navItems.enumerated() {
            item.isChosen = index == sender.tag
            scrolls[index].isHidden = index != sender.tag
        }
        scrollToTop()
    }

    /// App identity at the top of the sidebar.
    /// One tab's content: a scroll view whose sections start at the top.
    private func versionLabel() -> NSView {
        let v = NSTextField(labelWithString: "\(AppInfo.version) (build \(AppInfo.build))")
        v.font = AppFont.font(TypeSize.body, weight: .medium)
        v.textColor = UI.ink2
        return v
    }

    private func companyLabel() -> NSView {
        let c = NSTextField(labelWithString: AppInfo.company)
        c.font = AppFont.font(TypeSize.body, weight: .medium)
        c.textColor = UI.ink2
        return c
    }

    @objc private func openWebsite() {
        NSWorkspace.shared.open(AppInfo.website)
    }
}

/// A sidebar entry: an icon and a title, highlighted when its page is showing.
/// A view whose origin is at the top-left, like most scroll content.
final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
