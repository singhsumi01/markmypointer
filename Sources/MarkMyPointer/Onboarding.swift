import AppKit

/// First-run setup, laid out like Settings: a sidebar of steps on the left, the chosen step's options on the right.
/// Every option from Settings is here, each step can be skipped, and anything skipped stays changeable in Settings.
final class OnboardingWindowController: NSWindowController, NSWindowDelegate {
    /// Called once when the user finishes or skips, so the menu can refresh.
    var onComplete: (() -> Void)?

    private let controls: PreferenceControls
    private var pages: [NSView] = []
    private var navItems: [NavItem] = []
    private var previews: [RingPreview] = []
    private var step = 0
    private var completed = false

    private let backButton = PillButton(title: Copy.back, kind: .secondary)
    private let nextButton = PillButton(title: Copy.getStarted, kind: .primary)
    private let skipButton = GhostButton(title: Copy.skipSetup)

    init(controls: PreferenceControls) {
        self.controls = controls
        super.init(window: nil)
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Metric.windowWidth, height: Metric.windowHeight),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Welcome to \(AppInfo.name)"
        w.titlebarAppearsTransparent = true
        w.center()
        w.backgroundColor = UI.canvas
        w.minSize = NSSize(width: Metric.windowMinWidth, height: Metric.windowMinHeight)
        w.delegate = self
        window = w
        w.contentView = buildContent()
        NotificationCenter.default.addObserver(self, selector: #selector(refreshPreviews),
                                               name: .preferencesChanged, object: nil)
        show(0, animated: false)
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Layout

    private func buildContent() -> NSView {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: Metric.windowWidth, height: Metric.windowHeight))
        root.wantsLayer = true

        // Sidebar: one entry per step, the same look as Settings.
        let titles = [Copy.stepWelcome, Copy.stepLook, Copy.stepMotion, Copy.navWhen, Copy.stepStart, Copy.stepFinish]
        let symbols = ["hand.wave", "paintpalette", "arrow.triangle.2.circlepath", "clock", "power", "checkmark.seal"]
        navItems = zip(titles, symbols).map { NavItem(title: $0, symbol: $1) }
        for (index, item) in navItems.enumerated() {
            item.tag = index
            item.target = self
            item.action = #selector(selectStep(_:))
        }
        let sidebar = SidebarKit.sidebar(navItems: navItems, bottom: NSView())

        // Pages: only the current step is visible.
        pages = [welcomePage(), lookPage(), motionPage(), visibilityPage(), startupPage(), donePage()]
        let pageHost = NSView()
        for (index, page) in pages.enumerated() {
            page.isHidden = index != 0
            pageHost.addSubview(page)
            page.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                page.topAnchor.constraint(equalTo: pageHost.topAnchor),
                page.bottomAnchor.constraint(equalTo: pageHost.bottomAnchor),
                page.leadingAnchor.constraint(equalTo: pageHost.leadingAnchor),
                page.trailingAnchor.constraint(equalTo: pageHost.trailingAnchor),
            ])
        }
        pageHost.setContentHuggingPriority(.defaultLow, for: .horizontal)

        backButton.target = self; backButton.action = #selector(goBack)
        nextButton.target = self; nextButton.action = #selector(goNext)
        nextButton.keyEquivalent = "\r"
        skipButton.target = self; skipButton.action = #selector(skip)

        // Footer: Skip on the left; Back and Continue on the right, in the same inset as the page.
        let footer = NSStackView(views: [skipButton, NSView(), backButton, nextButton])
        footer.orientation = .horizontal
        footer.spacing = Space.s
        footer.edgeInsets = NSEdgeInsets(top: Space.s, left: Metric.contentInset, bottom: Space.m, right: Metric.contentInset)
        footer.translatesAutoresizingMaskIntoConstraints = false

        let content = NSStackView(views: [pageHost, SidebarKit.divider(), footer])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 0
        content.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let split = NSStackView(views: [sidebar, content])
        split.orientation = .horizontal
        split.alignment = .top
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
            pageHost.widthAnchor.constraint(equalTo: content.widthAnchor),
            footer.widthAnchor.constraint(equalTo: content.widthAnchor),
        ])
        AppFont.apply(to: root)
        return root
    }

    // MARK: - Pages (each is a Settings-style page: heading, optional preview, cards)

    private func welcomePage() -> NSView {
        SidebarKit.pageScroll(sections: [
            SidebarKit.pageHeading("Find your pointer at a glance"),
            makeCard(bodyText("\(AppInfo.name) draws a ring around your pointer, so it's easy to spot on a busy screen. Everything stays on this Mac.")),
            makeCard(bodyText("Setup takes about a minute. Skip it now and change everything later in Settings.")),
        ])
    }

    private func lookPage() -> NSView {
        SidebarKit.pageScroll(sections: [
            SidebarKit.pageHeading("Choose a look"),
            makePreview(),
            makeCard(SidebarKit.stack(controls.ringRows())),
            makeCard(SidebarKit.stack(controls.fontRows())),
        ])
    }

    private func motionPage() -> NSView {
        SidebarKit.pageScroll(sections: [
            SidebarKit.pageHeading("Set the motion"),
            makePreview(),
            makeCard(SidebarKit.stack(controls.motionRows())),
            makeCard(SidebarKit.stack(controls.cursorRows())),
        ])
    }

    private func visibilityPage() -> NSView {
        SidebarKit.pageScroll(sections: [
            SidebarKit.pageHeading("When should it show?"),
            makeCard(SidebarKit.stack(controls.visibilityRows())),
        ])
    }

    private func startupPage() -> NSView {
        SidebarKit.pageScroll(sections: [
            SidebarKit.pageHeading("Start with your Mac"),
            makeCard(SidebarKit.stack(controls.startupRows())),
        ])
    }

    private func donePage() -> NSView {
        let shortcut = Prefs.hotKeyEnabled
            ? HotKey.describe(keyCode: Prefs.hotKeyCode, modifiers: Prefs.hotKeyModifiers)
            : "off"
        return SidebarKit.pageScroll(sections: [
            SidebarKit.pageHeading("You're all set"),
            makeCard(bodyText("\(AppInfo.name) is in your menu bar. Shortcut: \(shortcut). Open Settings from the menu anytime to change anything.")),
        ])
    }

    private func bodyText(_ text: String) -> NSTextField {
        let t = NSTextField(wrappingLabelWithString: text)
        t.font = AppFont.font(TypeSize.body)
        t.textColor = UI.ink2
        t.preferredMaxLayoutWidth = Metric.captionWidth
        return t
    }

    private func makePreview() -> RingPreview {
        let preview = RingPreview(frame: .zero)
        preview.translatesAutoresizingMaskIntoConstraints = false
        preview.heightAnchor.constraint(equalToConstant: Metric.previewHeight).isActive = true
        previews.append(preview)
        preview.refresh(color: Prefs.leftColor)
        return preview
    }

    @objc private func refreshPreviews() {
        previews.forEach { $0.refresh(color: Prefs.leftColor) }
        if let root = window?.contentView { AppFont.apply(to: root) }
    }

    // MARK: - Navigation

    @objc private func selectStep(_ sender: NavItem) {
        show(sender.tag)
    }

    private func show(_ index: Int, animated: Bool = true) {
        let target = max(0, min(index, pages.count - 1))
        let old = pages[step]
        let new = pages[target]
        step = target
        for (i, item) in navItems.enumerated() { item.isChosen = i == target }
        updateFooter()
        guard animated, old !== new else {
            pages.forEach { $0.isHidden = $0 !== new }
            new.alphaValue = 1
            return
        }
        new.isHidden = false
        new.alphaValue = 0
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = Timing.pageTransitionSeconds
            ctx.allowsImplicitAnimation = true
            old.animator().alphaValue = 0
            new.animator().alphaValue = 1
        }, completionHandler: { [weak self] in
            guard let self, old !== self.pages[self.step] else { return }
            old.isHidden = true
        })
    }

    private func updateFooter() {
        let last = pages.count - 1
        backButton.isHidden = step == 0
        skipButton.isHidden = step == last
        nextButton.title = step == last ? Copy.finishSetup : (step == 0 ? Copy.getStarted : Copy.continueStep)
        nextButton.invalidateIntrinsicContentSize()
    }

    @objc private func goBack() { show(step - 1) }

    @objc private func goNext() {
        if step == pages.count - 1 { complete() } else { show(step + 1) }
    }

    /// Skip keeps the defaults and anything already chosen; every option stays available in Settings.
    @objc private func skip() {
        complete()
    }

    private func complete() {
        guard !completed else { return }
        completed = true
        Prefs.onboardingDone = true
        onComplete?()
        window?.close()
    }

    /// Closing the window counts as finishing, so it never reappears uninvited.
    func windowWillClose(_ notification: Notification) {
        if !completed { complete() }
    }
}
