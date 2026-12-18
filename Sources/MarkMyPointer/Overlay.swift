import AppKit

/// Constants for the pointer trail and spotlight, so their look is tuned in one place.
enum OverlayMetric {
    static let trailLength = 18
    static let trailRadius: CGFloat = 7            // newest dot
    static let trailMinRadius: CGFloat = 3         // oldest dot
    static let trailAlpha: CGFloat = 0.45
    static let trailRestSeconds: TimeInterval = 0.4 // the trail clears once the pointer has rested this long
    static let spotlightRadius: CGFloat = 110
    static let spotlightDim: CGFloat = 0.6
    static let frameRate: Double = 60
}

/// Full-screen, click-through layer that draws the pointer trail and the spotlight.
/// It is ordered out whenever neither is active, so it costs nothing when unused.
final class OverlayWindow {
    private let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
    private let dimLayer = CAShapeLayer()
    private let trailLayer = CAShapeLayer()
    private var trail: [CGPoint] = []
    private var lastMove = Date.distantPast
    private var spotlightTimer: Timer?
    /// Global screen position of the overlay's bottom-left corner; layer paths are drawn relative to it.
    private var origin = CGPoint.zero

    init() {
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let view = NSView()
        view.wantsLayer = true
        window.contentView = view
        dimLayer.fillRule = .evenOdd
        dimLayer.fillColor = NSColor.black.withAlphaComponent(OverlayMetric.spotlightDim).cgColor
        dimLayer.isHidden = true
        view.layer?.addSublayer(dimLayer)
        view.layer?.addSublayer(trailLayer)
    }

    /// Adds the pointer position to the trail while it moves, and clears the trail once it rests.
    func updateTrail(at point: CGPoint, moved: Bool, colour: NSColor) {
        if moved {
            show()
            lastMove = Date()
            trail.append(point)
            if trail.count > OverlayMetric.trailLength {
                trail.removeFirst(trail.count - OverlayMetric.trailLength)
            }
            drawTrail(colour)
        } else if !trail.isEmpty, Date().timeIntervalSince(lastMove) > OverlayMetric.trailRestSeconds {
            clearTrail()
        }
    }

    func clearTrail() {
        trail.removeAll()
        trailLayer.path = nil
        hideIfIdle()
    }

    /// Turns the spotlight on or off. While on, it dims the screen except a circle that follows the pointer.
    /// It stays on until it is turned off. Returns the new state.
    @discardableResult
    func toggleSpotlight() -> Bool {
        if spotlightTimer != nil {
            spotlightTimer?.invalidate()
            spotlightTimer = nil
            dimLayer.isHidden = true
            hideIfIdle()
            return false
        }
        show()
        dimLayer.isHidden = false
        drawSpotlight()
        spotlightTimer = Timer.scheduledTimer(withTimeInterval: 1 / OverlayMetric.frameRate, repeats: true) { [weak self] _ in
            self?.drawSpotlight()
        }
        return true
    }

    var isSpotlightOn: Bool { spotlightTimer != nil }

    private func drawTrail(_ colour: NSColor) {
        let path = CGMutablePath()
        let count = CGFloat(trail.count)
        for (index, p) in trail.enumerated() {
            let t = CGFloat(index + 1) / count   // 1 = newest dot
            let r = OverlayMetric.trailMinRadius + (OverlayMetric.trailRadius - OverlayMetric.trailMinRadius) * t
            path.addEllipse(in: CGRect(x: p.x - origin.x - r, y: p.y - origin.y - r, width: 2 * r, height: 2 * r))
        }
        trailLayer.path = path
        trailLayer.fillColor = colour.withAlphaComponent(OverlayMetric.trailAlpha).cgColor
    }

    private func drawSpotlight() {
        let p = NSEvent.mouseLocation
        let r = OverlayMetric.spotlightRadius
        let path = CGMutablePath()
        path.addRect(CGRect(origin: .zero, size: window.frame.size))
        path.addEllipse(in: CGRect(x: p.x - origin.x - r, y: p.y - origin.y - r, width: 2 * r, height: 2 * r))
        dimLayer.path = path
    }

    /// Covers every connected screen, so the trail and spotlight work across displays.
    private func fitToScreens() {
        let frame = NSScreen.screens.map(\.frame).reduce(CGRect.null) { $0.union($1) }
        guard !frame.isNull, window.frame != frame else { return }
        window.setFrame(frame, display: false)
        origin = frame.origin
        let bounds = CGRect(origin: .zero, size: frame.size)
        dimLayer.frame = bounds
        trailLayer.frame = bounds
    }

    private func show() {
        fitToScreens()
        window.orderFrontRegardless()
    }

    private func hideIfIdle() {
        guard trail.isEmpty, spotlightTimer == nil else { return }
        window.orderOut(nil)
    }
}
