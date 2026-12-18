import AppKit

/// Ring drawing constants, so the geometry is tuned in one place.
enum RingMetric {
    static let windowScale: CGFloat = 3          // window side = size × scale + inset
    static let windowInset: CGFloat = 16
    static let pulseAmplitude: CGFloat = 0.12
    static let rippleGrowth: CGFloat = 1.0       // ripple reaches 1 + growth × ring diameter
    static let rippleDuration: CFTimeInterval = 0.6
    static let rippleAlpha: CGFloat = 0.55      // paler, closer to the demo's click ring
    static let dashLength: CGFloat = 2.5         // × line width
    static let dashGap: CGFloat = 1.5
    static let dotSpacing: CGFloat = 2.2
    static let innerOffset: CGFloat = 2          // double ring inset × line width
    static let segments = 4
    static let orbitDots = 10
    static let cometSteps = 16
    static let cometSweep: CGFloat = 9
    static let cometLength: CGFloat = 9.5
    static let swirlArcs = 5
    static let swirlSweep: CGFloat = 58         // degrees per arc
    static let swirlWeight: CGFloat = 1.9       // × line width, thick enough for round ends to read
    static let swirlMinAlpha: CGFloat = 0.35    // tail opacity; the head of each arc is fully opaque
    static let idleFadeSeconds: TimeInterval = 1.0
    static let frameRate: Double = 60
    static let moveTolerance: CGFloat = 0.5
    static let glyphOutlineWidth: CGFloat = 2.6
    static let glyphStrokeWidth: CGFloat = 1.2
    static let glyphOutlineAlpha: CGFloat = 0.55
}

enum RingStyle: String, CaseIterable {
    case iconRing, swirl, solid, dashed, dotted, double, filled, arc, orbit, segmented, dual, comet

    var title: String {
        switch self {
        case .iconRing: return "Icon"
        case .swirl: return "Swirl"
        case .solid: return "Solid"
        case .dashed: return "Dashed"
        case .dotted: return "Dotted"
        case .double: return "Double"
        case .filled: return "Filled"
        case .arc: return "Arc"
        case .orbit: return "Orbit Dots"
        case .segmented: return "Segmented"
        case .dual: return "Dual Arc"
        case .comet: return "Comet"
        }
    }
}

enum CursorGlyph: String, CaseIterable {
    case none, arrow, crosshair, dot

    var title: String {
        switch self {
        case .none: return "None"
        case .arrow: return "Arrow"
        case .crosshair: return "Crosshair"
        case .dot: return "Dot"
        }
    }
}

/// When the ring is visible.
enum ShowMode: String, CaseIterable {
    case always, idle, hotkey

    var title: String {
        switch self {
        case .always: return "Always"
        case .idle: return "When Cursor Is Idle"
        case .hotkey: return "Only When Hotkey Is Pressed"
        }
    }
}

enum RingAnimation: String, CaseIterable {
    case none, rotate, pulse, both

    var title: String {
        switch self {
        case .none: return "None"
        case .rotate: return "Rotate"
        case .pulse: return "Pulse"
        case .both: return "Rotate + Pulse"
        }
    }
}

/// Draws one ring. The geometry is painted once into its own sublayer, and rotation and pulse are
/// Core Animation transforms on that sublayer, so the ring turns around its own centre on the GPU.
final class RingView: NSView, CALayerDelegate {
    var color: NSColor = Prefs.leftColor { didSet { ringLayer.setNeedsDisplay() } }
    var diameter: CGFloat = Prefs.size { didSet { ringLayer.setNeedsDisplay() } }
    var lineWidth: CGFloat = Prefs.width { didSet { ringLayer.setNeedsDisplay() } }
    var style: RingStyle = Prefs.ringStyle { didSet { ringLayer.setNeedsDisplay(); restartAnimations() } }
    var animation: RingAnimation = Prefs.ringAnimation { didSet { restartAnimations() } }
    var rotationSpeed: Double = Prefs.rotationSpeed { didSet { restartAnimations() } }
    var pulseSpeed: Double = Prefs.pulseSpeed { didSet { restartAnimations() } }
    var reverse: Bool = Prefs.reverseRotation { didSet { restartAnimations() } }
    var styleColor: NSColor = Prefs.styleColor { didSet { ringLayer.setNeedsDisplay() } }

    /// Opacity is a layer property, so fading never redraws.
    var alpha: CGFloat = 1 {
        didSet { ringLayer.opacity = Float(alpha) }
    }

    private let ringLayer = CALayer()
    private static let ringKey = "ring.rotate"
    private static let pulseKey = "ring.pulse"

    /// Bundled ring artwork (transparent background), loaded once.
    static let iconImage: NSImage? = {
        guard let url = Bundle.main.url(forResource: "ring-icon", withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }()

    /// Square window side: room for pulsing, rotation and the click ripple.
    static func windowSide(for size: CGFloat) -> CGFloat {
        size * RingMetric.windowScale + RingMetric.windowInset
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        ringLayer.delegate = self
        ringLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2
        layer?.addSublayer(ringLayer)
        placeRingLayer()
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { false }

    override func layout() {
        super.layout()
        placeRingLayer()
    }

    /// Keeps the ring sublayer the same size as the view and centred in it, rotating about its centre.
    private func placeRingLayer() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ringLayer.bounds = bounds
        ringLayer.position = CGPoint(x: bounds.midX, y: bounds.midY)
        ringLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        CATransaction.commit()
        ringLayer.setNeedsDisplay()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        restartAnimations()
    }

    /// Starts or stops the rotate and pulse animations to match the settings.
    func restartAnimations() {
        ringLayer.removeAnimation(forKey: RingView.ringKey)
        ringLayer.removeAnimation(forKey: RingView.pulseKey)
        guard !UI.reduceMotion else { return }   // Reduce Motion: keep the ring still
        if animation == .rotate || animation == .both {
            let spin = CABasicAnimation(keyPath: "transform.rotation.z")
            let turn = (reverse ? 1.0 : -1.0) * 2 * Double.pi
            spin.fromValue = 0
            spin.toValue = turn
            spin.duration = 360 / max(rotationSpeed, 1)
            spin.repeatCount = .infinity
            spin.timingFunction = CAMediaTimingFunction(name: .linear)
            ringLayer.add(spin, forKey: RingView.ringKey)
        }
        if animation == .pulse || animation == .both {
            let pulse = CABasicAnimation(keyPath: "transform.scale")
            pulse.fromValue = 1 - RingMetric.pulseAmplitude
            pulse.toValue = 1 + RingMetric.pulseAmplitude
            pulse.duration = 0.5 / max(pulseSpeed, 0.05)
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            ringLayer.add(pulse, forKey: RingView.pulseKey)
        }
    }

    /// Click ripple: a ring that grows and fades from the centre, run on the GPU.
    func addRipple(color: NSColor) {
        guard let layer, !UI.reduceMotion else { return }
        let d = diameter
        let ripple = CAShapeLayer()
        ripple.bounds = CGRect(x: 0, y: 0, width: d, height: d)
        ripple.position = CGPoint(x: bounds.midX, y: bounds.midY)
        ripple.path = CGPath(ellipseIn: ripple.bounds, transform: nil)
        ripple.fillColor = nil
        ripple.strokeColor = color.cgColor
        ripple.lineWidth = lineWidth
        layer.addSublayer(ripple)

        let grow = CABasicAnimation(keyPath: "transform.scale")
        grow.fromValue = 1
        grow.toValue = 1 + 2 * RingMetric.rippleGrowth
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = RingMetric.rippleAlpha
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [grow, fade]
        group.duration = RingMetric.rippleDuration
        group.isRemovedOnCompletion = false
        group.fillMode = .forwards
        ripple.add(group, forKey: "ripple")
        DispatchQueue.main.asyncAfter(deadline: .now() + RingMetric.rippleDuration) { [weak ripple] in
            ripple?.removeFromSuperlayer()
        }
    }

    /// CALayerDelegate: paints the ring into its sublayer.
    func draw(_ layer: CALayer, in ctx: CGContext) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        paintRing()
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Paints the static geometry of the chosen style, centred in the ring sublayer.
    private func paintRing() {
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        let d = diameter
        let r = d / 2 - lineWidth / 2
        let circle = NSRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)
        // Swirl has its own default colour; every other style uses the chosen colour.
        let base = style == .swirl ? styleColor : color
        base.setFill()
        base.setStroke()

        switch style {
        case .iconRing:
            if let img = RingView.iconImage {
                img.draw(in: circle.insetBy(dx: -lineWidth / 2, dy: -lineWidth / 2),
                         from: .zero, operation: .sourceOver, fraction: 1)
            }
        case .swirl:
            let n = RingMetric.swirlArcs
            let step = 360 / CGFloat(n)
            for i in 0..<n {
                let start = CGFloat(i) * step
                let fade = RingMetric.swirlMinAlpha + (1 - RingMetric.swirlMinAlpha) * CGFloat(i + 1) / CGFloat(n)
                base.withAlphaComponent(fade).setStroke()
                let arcPath = arc(c, r, start, start + RingMetric.swirlSweep)
                arcPath.lineWidth = lineWidth * RingMetric.swirlWeight
                arcPath.lineCapStyle = .round
                arcPath.stroke()
            }
        case .solid:
            stroke(NSBezierPath(ovalIn: circle))
        case .dashed:
            let p = NSBezierPath(ovalIn: circle)
            p.setLineDash([lineWidth * RingMetric.dashLength, lineWidth * RingMetric.dashGap], count: 2, phase: 0)
            stroke(p)
        case .dotted:
            let p = NSBezierPath(ovalIn: circle)
            p.setLineDash([0, lineWidth * RingMetric.dotSpacing], count: 2, phase: 0)
            stroke(p, round: true)
        case .double:
            stroke(NSBezierPath(ovalIn: circle))
            let inset = lineWidth * RingMetric.innerOffset
            let inner = circle.insetBy(dx: inset, dy: inset)
            if inner.width > 0 { stroke(NSBezierPath(ovalIn: inner)) }
        case .filled:
            NSBezierPath(ovalIn: NSRect(x: c.x - d / 2, y: c.y - d / 2, width: d, height: d)).fill()
        case .arc:
            stroke(arc(c, r, 0, 270), round: true)
        case .segmented:
            let step = 360 / CGFloat(RingMetric.segments)
            for i in 0..<RingMetric.segments {
                let s = CGFloat(i) * step
                stroke(arc(c, r, s, s + step * 2 / 3), round: true)
            }
        case .dual:
            stroke(arc(c, r, 0, 130), round: true)
            stroke(arc(c, r, 180, 310), round: true)
        case .orbit:
            let dotR = max(1.5, lineWidth * 0.9)
            for i in 0..<RingMetric.orbitDots {
                let a = CGFloat(i) * 360 / CGFloat(RingMetric.orbitDots) * .pi / 180
                let p = NSPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
                NSBezierPath(ovalIn: NSRect(x: p.x - dotR, y: p.y - dotR, width: 2 * dotR, height: 2 * dotR)).fill()
            }
        case .comet:
            for i in 0..<RingMetric.cometSteps {
                let s = CGFloat(i) * RingMetric.cometSweep
                base.withAlphaComponent(CGFloat(i + 1) / CGFloat(RingMetric.cometSteps)).setStroke()
                stroke(arc(c, r, s, s + RingMetric.cometLength))
            }
        }
    }

    private func arc(_ c: NSPoint, _ r: CGFloat, _ start: CGFloat, _ end: CGFloat) -> NSBezierPath {
        let p = NSBezierPath()
        p.appendArc(withCenter: c, radius: r, startAngle: start, endAngle: end)
        return p
    }

    private func stroke(_ path: NSBezierPath, round: Bool = false) {
        path.lineWidth = lineWidth
        if round { path.lineCapStyle = .round }
        path.stroke()
    }
}

/// The pointer glyph, drawn above the ring so it never rotates or pulses.
final class GlyphView: NSView {
    var glyph: CursorGlyph = Prefs.cursorGlyph { didSet { needsDisplay = true } }
    var glyphSize: CGFloat = CGFloat(Prefs.cursorSize) { didSet { needsDisplay = true } }

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let c = NSPoint(x: bounds.midX, y: bounds.midY)
        let g = glyphSize
        func outlined(_ path: NSBezierPath, fill: Bool) {
            path.lineJoinStyle = .round
            path.lineCapStyle = .round
            NSColor.black.withAlphaComponent(RingMetric.glyphOutlineAlpha).setStroke()
            path.lineWidth = RingMetric.glyphOutlineWidth
            path.stroke()
            if fill {
                NSColor.white.setFill()
                path.fill()
            } else {
                NSColor.white.setStroke()
                path.lineWidth = RingMetric.glyphStrokeWidth
                path.stroke()
            }
        }
        switch glyph {
        case .none:
            return
        case .dot:
            let r = g * 0.22
            outlined(NSBezierPath(ovalIn: NSRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), fill: true)
        case .crosshair:
            let gap = g * 0.18, reach = g / 2
            let p = NSBezierPath()
            p.move(to: NSPoint(x: c.x, y: c.y + gap)); p.line(to: NSPoint(x: c.x, y: c.y + reach))
            p.move(to: NSPoint(x: c.x, y: c.y - gap)); p.line(to: NSPoint(x: c.x, y: c.y - reach))
            p.move(to: NSPoint(x: c.x + gap, y: c.y)); p.line(to: NSPoint(x: c.x + reach, y: c.y))
            p.move(to: NSPoint(x: c.x - gap, y: c.y)); p.line(to: NSPoint(x: c.x - reach, y: c.y))
            outlined(p, fill: false)
        case .arrow:
            // Arrow outline in unit coordinates (tip at the origin, y pointing down).
            let outline: [(CGFloat, CGFloat)] = [(0, 0), (0, 0.8), (0.22, 0.62), (0.38, 0.98),
                                                 (0.52, 0.92), (0.37, 0.56), (0.66, 0.56)]
            let origin = NSPoint(x: c.x - g * 0.33, y: c.y + g * 0.49)
            let p = NSBezierPath()
            for (i, pt) in outline.enumerated() {
                let point = NSPoint(x: origin.x + pt.0 * g, y: origin.y - pt.1 * g)
                if i == 0 { p.move(to: point) } else { p.line(to: point) }
            }
            p.close()
            outlined(p, fill: true)
        }
    }
}

/// Ring and glyph together, sized and positioned from the settings.
final class RingStack: NSView {
    let ring = RingView()
    let glyph = GlyphView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        ring.frame = bounds
        ring.autoresizingMask = [.width, .height]
        glyph.frame = bounds
        glyph.autoresizingMask = [.width, .height]
        addSubview(ring)
        addSubview(glyph)
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Applies every ring setting in one place.
    func apply(color: NSColor) {
        ring.color = color
        ring.styleColor = Prefs.styleColor
        ring.diameter = Prefs.size
        ring.lineWidth = Prefs.width
        ring.style = Prefs.ringStyle
        ring.animation = Prefs.ringAnimation
        ring.rotationSpeed = Prefs.rotationSpeed
        ring.pulseSpeed = Prefs.pulseSpeed
        ring.reverse = Prefs.reverseRotation
        glyph.glyph = Prefs.cursorGlyph
        glyph.glyphSize = CGFloat(Prefs.cursorSize)
    }
}

final class CursorHighlighter {
    private let window: NSWindow
    private let stack = RingStack()
    private var timer: Timer?
    private var lastPoint = NSEvent.mouseLocation
    private var lastMove = Date()
    private var lastButtons = 0
    private var needsReposition = true
    private var lastAlpha: CGFloat = 1
    // Settings read by the 60 Hz tick are cached here; refresh() updates them when something changes.
    private var showMode = Prefs.showMode
    private var idleSeconds = Prefs.idleSeconds
    private var inactiveOpacity = Prefs.inactiveOpacity
    private var clickRipple = Prefs.clickRipple
    private var leftColour = Prefs.leftColor
    private var rightColour = Prefs.rightColor
    private(set) var isRunning = false
    private var trailOn = Prefs.trailEnabled
    private var hideRingInSpotlight = Prefs.hideRingInSpotlight
    private var trailColour = Prefs.ringStyle == .swirl ? Prefs.styleColor : Prefs.leftColor
    private let overlay = OverlayWindow()

    init() {
        window = NSWindow(contentRect: NSRect(origin: .zero, size: NSSize(width: 200, height: 200)),
                          styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        stack.frame = window.contentView?.bounds ?? .zero
        stack.autoresizingMask = [.width, .height]
        window.contentView = stack
        refresh()
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        window.orderFrontRegardless()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / RingMetric.frameRate, repeats: true) { [weak self] _ in self?.tick() }
    }

    func stop() {
        isRunning = false
        overlay.clearTrail()
        timer?.invalidate(); timer = nil
        window.orderOut(nil)
    }

    /// Turns the spotlight on or off. Returns the new state.
    @discardableResult
    func toggleSpotlight() -> Bool {
        overlay.toggleSpotlight()
    }

    var isSpotlightOn: Bool { overlay.isSpotlightOn }

    /// Re-applies the settings (called after the user changes them).
    func refresh() {
        showMode = Prefs.showMode
        idleSeconds = Prefs.idleSeconds
        inactiveOpacity = Prefs.inactiveOpacity
        clickRipple = Prefs.clickRipple
        trailOn = Prefs.trailEnabled
        hideRingInSpotlight = Prefs.hideRingInSpotlight
        // The trail uses the same colour as the ring: the style colour for Swirl, otherwise the click colour.
        trailColour = Prefs.ringStyle == .swirl ? Prefs.styleColor : Prefs.leftColor
        if !trailOn { overlay.clearTrail() }
        leftColour = Prefs.leftColor
        rightColour = Prefs.rightColor
        stack.apply(color: leftColour)
        let side = RingView.windowSide(for: Prefs.size)
        window.setContentSize(NSSize(width: side, height: side))
        needsReposition = true
    }

    /// Only the window position changes per tick; the ring itself animates on the GPU.
    private func tick() {
        let p = NSEvent.mouseLocation
        let buttons = NSEvent.pressedMouseButtons
        let moved = hypot(p.x - lastPoint.x, p.y - lastPoint.y) > RingMetric.moveTolerance
        if moved { lastMove = Date() }
        lastPoint = p
        if trailOn { overlay.updateTrail(at: p, moved: moved, colour: trailColour) }

        if moved || needsReposition {
            let side = RingView.windowSide(for: Prefs.size)
            window.setFrameOrigin(NSPoint(x: p.x - side / 2, y: p.y - side / 2))
            needsReposition = false
        }

        // Bit 0 = left button, bit 1 = right button.
        let leftBit = 0x1, rightBit = 0x2
        let leftDown = buttons & leftBit != 0
        let rightDown = buttons & rightBit != 0

        // A newly pressed button starts a click ripple in that button's colour.
        let newPresses = buttons & ~lastButtons & (leftBit | rightBit)
        lastButtons = buttons & (leftBit | rightBit)
        if newPresses != 0 && clickRipple {
            stack.ring.addRipple(color: newPresses & rightBit != 0 ? rightColour : leftColour)
        }

        let idleFor = Date().timeIntervalSince(lastMove)
        let alpha: CGFloat = (!leftDown && !rightDown && idleFor > RingMetric.idleFadeSeconds) ? inactiveOpacity : 1
        if alpha != lastAlpha {
            stack.ring.alpha = alpha
            lastAlpha = alpha
        }
        var visible: CGFloat = (showMode == .idle && idleFor < idleSeconds) ? 0 : 1
        if hideRingInSpotlight && overlay.isSpotlightOn { visible = 0 }
        if window.alphaValue != visible { window.alphaValue = visible }
    }
}

/// Live preview used in the Settings window. Its animations run on the GPU, so it costs little.
final class RingPreview: NSView {
    private let stack = RingStack()
    private var lastColor: NSColor = Prefs.leftColor

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = Radius.card
        layer?.masksToBounds = true
        stack.frame = bounds
        stack.autoresizingMask = [.width, .height]
        addSubview(stack)
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Stage background: flat tone with a faint dot grid, so the ring reads as floating.
    override func draw(_ dirtyRect: NSRect) {
        UI.stage.setFill()
        bounds.fill()
        UI.ink.withAlphaComponent(0.06).setFill()
        var y = Metric.dotGrid * 0.75
        while y < bounds.height {
            var x = Metric.dotGrid * 0.75
            while x < bounds.width {
                NSBezierPath(ovalIn: NSRect(x: x, y: y, width: Metric.dotSize, height: Metric.dotSize)).fill()
                x += Metric.dotGrid
            }
            y += Metric.dotGrid
        }
    }

    /// Size depends on the view's height, so re-apply after every layout pass.
    override func layout() {
        super.layout()
        refresh(color: lastColor)
    }

    func refresh(color: NSColor) {
        lastColor = color
        stack.apply(color: color)
        stack.ring.diameter = min(Prefs.size, bounds.height * Metric.previewRingFraction)
        stack.ring.alpha = Prefs.inactiveOpacity
    }
}
