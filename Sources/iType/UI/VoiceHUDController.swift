import Cocoa
import Combine
import QuartzCore

// MARK: - Monochrome Theme Palette

private struct VoiceCapsulePalette {
    let isDark: Bool
    let capsuleBg: NSColor
    let ink: NSColor
    let muted: NSColor
    let border: NSColor
    let borderStrong: NSColor
    let chipBg: NSColor
    let hoverBg: NSColor
    let badgeBg: NSColor
    let badgeTopBg: NSColor
    let badgeBottomBg: NSColor
    let badgeInk: NSColor
    let waveRGB: (CGFloat, CGFloat, CGFloat)
    let errRed: NSColor

    static func resolve(for tone: VoiceHubCapsuleTone, appearance: NSAppearance) -> VoiceCapsulePalette {
        let dark: Bool
        switch tone {
        case .dark:
            dark = true
        case .light:
            dark = false
        case .auto:
            dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        }

        if dark {
            return VoiceCapsulePalette(
                isDark: true,
                capsuleBg: NSColor(srgbRed: 0.086, green: 0.086, blue: 0.102, alpha: 0.94),
                ink: NSColor(srgbRed: 0.957, green: 0.957, blue: 0.961, alpha: 1.0),
                muted: NSColor(srgbRed: 0.631, green: 0.631, blue: 0.667, alpha: 1.0),
                border: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.14),
                borderStrong: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.24),
                chipBg: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.09),
                hoverBg: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.14),
                badgeBg: NSColor(srgbRed: 0.957, green: 0.957, blue: 0.961, alpha: 1.0),
                badgeTopBg: NSColor(srgbRed: 1.000, green: 1.000, blue: 1.000, alpha: 1.0),
                badgeBottomBg: NSColor(srgbRed: 0.894, green: 0.894, blue: 0.906, alpha: 1.0),
                badgeInk: NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0),
                waveRGB: (0.957, 0.957, 0.961),
                errRed: NSColor(srgbRed: 0.863, green: 0.149, blue: 0.149, alpha: 1.0)
            )
        } else {
            return VoiceCapsulePalette(
                isDark: false,
                capsuleBg: NSColor(srgbRed: 0.988, green: 0.988, blue: 0.992, alpha: 0.94),
                ink: NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0),
                muted: NSColor(srgbRed: 0.443, green: 0.443, blue: 0.478, alpha: 1.0),
                border: NSColor(srgbRed: 0.035, green: 0.035, blue: 0.043, alpha: 0.11),
                borderStrong: NSColor(srgbRed: 0.035, green: 0.035, blue: 0.043, alpha: 0.20),
                chipBg: NSColor(srgbRed: 0.035, green: 0.035, blue: 0.043, alpha: 0.055),
                hoverBg: NSColor(srgbRed: 0.035, green: 0.035, blue: 0.043, alpha: 0.095),
                badgeBg: NSColor(srgbRed: 0.067, green: 0.067, blue: 0.078, alpha: 1.0),
                badgeTopBg: NSColor(srgbRed: 0.137, green: 0.137, blue: 0.157, alpha: 1.0),
                badgeBottomBg: NSColor(srgbRed: 0.043, green: 0.043, blue: 0.055, alpha: 1.0),
                badgeInk: NSColor(srgbRed: 0.980, green: 0.980, blue: 0.988, alpha: 1.0),
                waveRGB: (0.067, 0.067, 0.078),
                errRed: NSColor(srgbRed: 0.863, green: 0.149, blue: 0.149, alpha: 1.0)
            )
        }
    }
}

// MARK: - HUD Render Configuration

private struct VoiceHUDRenderConfig {
    let style: VoiceHubCapsuleStyle
    let hubIcon: HugeIcon
    let badgeStyle: VoiceHubBadgeStyle
    let iconAnimation: VoiceHubIconAnimation
    let waveStyle: VoiceHubWaveStyle
    let tailWaveEnabled: Bool
    let monolithLeadStyle: VoiceMonolithLeadStyle
    let monolithIdleBarEnabled: Bool
    let orbRingStyle: VoiceOrbRingStyle
    let tone: VoiceHubCapsuleTone

    static func fromSettings(_ s: InputSettings = .shared) -> VoiceHUDRenderConfig {
        VoiceHUDRenderConfig(
            style: s.voiceHubCapsuleStyle,
            hubIcon: s.voiceHubIcon.hugeIcon,
            badgeStyle: s.voiceHubBadgeStyle,
            iconAnimation: s.voiceHubIconAnimation,
            waveStyle: s.voiceHubWaveStyle,
            tailWaveEnabled: s.voiceHubTailWave,
            monolithLeadStyle: s.voiceMonolithLeadStyle,
            monolithIdleBarEnabled: s.voiceMonolithIdleBar,
            orbRingStyle: s.voiceOrbRingStyle,
            tone: s.voiceHubCapsuleTone
        )
    }
}

// MARK: - Shared Vertical Gradient Circle Helper

private func drawVerticalMonochromeOrb(in rect: CGRect, top: NSColor, bottom: NSColor, border: NSColor, borderWidth: CGFloat, ctx: CGContext) {
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    let path = CGPath(ellipseIn: rect, transform: nil)
    let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    if let gradient = CGGradient(
        colorsSpace: cs,
        colors: [top.cgColor, bottom.cgColor] as CFArray,
        locations: [0.0, 1.0]
    ) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: rect.midX, y: rect.maxY),
            end: CGPoint(x: rect.midX, y: rect.minY),
            options: []
        )
        ctx.restoreGState()
    } else {
        ctx.setFillColor(top.cgColor)
        ctx.addPath(path)
        ctx.fillPath()
    }
    if borderWidth > 0 {
        let inset = borderWidth * 0.5
        let borderPath = CGPath(ellipseIn: rect.insetBy(dx: inset, dy: inset), transform: nil)
        ctx.setLineWidth(borderWidth)
        ctx.setStrokeColor(border.cgColor)
        ctx.addPath(borderPath)
        ctx.strokePath()
    }
}

private func makeTaperedOrbitCrescentPath(
    center: CGPoint,
    radius: CGFloat,
    tailAngle: CGFloat,
    headAngle: CGFloat,
    maxHalfWidth: CGFloat,
    steps: Int = 44
) -> CGPath {
    let p = CGMutablePath()
    for i in 0...steps {
        let u = CGFloat(i) / CGFloat(steps)
        let a = tailAngle + (headAngle - tailAngle) * u
        let hw = maxHalfWidth * pow(u, 0.85)
        let pt = CGPoint(x: center.x + (radius + hw) * cos(a), y: center.y + (radius + hw) * sin(a))
        if i == 0 {
            p.move(to: pt)
        } else {
            p.addLine(to: pt)
        }
    }
    let dirSign: CGFloat = (headAngle >= tailAngle) ? 1.0 : -1.0
    let normalX = cos(headAngle)
    let normalY = sin(headAngle)
    let tangentX = -sin(headAngle) * dirSign
    let tangentY = cos(headAngle) * dirSign
    let hx = center.x + radius * normalX
    let hy = center.y + radius * normalY
    let capSteps = 10
    for j in 1..<capSteps {
        let phi = (CGFloat(j) / CGFloat(capSteps)) * .pi
        let pt = CGPoint(
            x: hx + maxHalfWidth * (cos(phi) * normalX + sin(phi) * tangentX),
            y: hy + maxHalfWidth * (cos(phi) * normalY + sin(phi) * tangentY)
        )
        p.addLine(to: pt)
    }
    for i in stride(from: steps, through: 0, by: -1) {
        let u = CGFloat(i) / CGFloat(steps)
        let a = tailAngle + (headAngle - tailAngle) * u
        let hw = maxHalfWidth * pow(u, 0.85)
        let pt = CGPoint(x: center.x + (radius - hw) * cos(a), y: center.y + (radius - hw) * sin(a))
        p.addLine(to: pt)
    }
    p.closeSubpath()
    return p
}

private func handleVoiceHUDPrimaryTap() {
    let mgr = VoiceInputManager.shared
    if mgr.isPreviewDemo {
        mgr.cancelSession()
    } else if mgr.isRecording {
        mgr.finishRecording()
    } else if mgr.isRecognizing || mgr.isErrorState {
        mgr.cancelSession()
    } else {
        mgr.toggleTapRecording()
    }
}

// MARK: - Non-Activating Floating Panel

private final class VoiceHUDPanel: NSPanel {
    var allowKeyFocus = false

    override var canBecomeKey: Bool { allowKeyFocus }
    override var canBecomeMain: Bool { false }
}

// MARK: - Reusable Glass Surface Container

private final class PassthroughBorderNSView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.borderWidth = 0.85
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}

private final class VoiceCapsuleSurfaceNSView: NSView {
    private let effectView = NSVisualEffectView()
    private let tintView = NSView()
    let contentView: NSView
    private let borderOverlay = PassthroughBorderNSView(frame: .zero)
    private let isPill: Bool

    init(contentView: NSView, isPill: Bool, cornerRadius: CGFloat) {
        self.contentView = contentView
        self.isPill = isPill
        let initialBounds = NSRect(origin: .zero, size: contentView.frame.size)
        super.init(frame: initialBounds)

        let curve: CALayerCornerCurve = isPill ? .circular : .continuous

        wantsLayer = true
        layer?.cornerCurve = curve
        layer?.cornerRadius = cornerRadius
        layer?.masksToBounds = true

        effectView.autoresizingMask = []
        effectView.material = .popover
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.wantsLayer = true
        effectView.layer?.cornerCurve = curve
        effectView.layer?.cornerRadius = cornerRadius
        effectView.layer?.masksToBounds = true
        addSubview(effectView)

        tintView.autoresizingMask = []
        tintView.wantsLayer = true
        tintView.layer?.cornerCurve = curve
        tintView.layer?.cornerRadius = cornerRadius
        tintView.layer?.masksToBounds = true
        addSubview(tintView)

        contentView.autoresizingMask = []
        contentView.frame = initialBounds
        addSubview(contentView)

        borderOverlay.autoresizingMask = []
        borderOverlay.layer?.cornerCurve = curve
        borderOverlay.layer?.cornerRadius = cornerRadius
        addSubview(borderOverlay)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        effectView.frame = bounds
        tintView.frame = bounds
        contentView.frame = bounds
        contentView.needsLayout = true
        contentView.layoutSubtreeIfNeeded()
        borderOverlay.frame = bounds
    }

    func apply(palette: VoiceCapsulePalette, cornerRadius: CGFloat, alpha: CGFloat = 1.0) {
        let curve: CALayerCornerCurve = isPill ? .circular : .continuous

        effectView.material = palette.isDark ? .hudWindow : .popover
        effectView.appearance = NSAppearance(named: palette.isDark ? .darkAqua : .aqua)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.cornerCurve = curve
        layer?.cornerRadius = cornerRadius
        layer?.opacity = Float(alpha)
        effectView.layer?.cornerCurve = curve
        effectView.layer?.cornerRadius = cornerRadius
        tintView.layer?.cornerCurve = curve
        tintView.layer?.cornerRadius = cornerRadius
        tintView.layer?.backgroundColor = palette.capsuleBg.cgColor
        borderOverlay.layer?.cornerCurve = curve
        borderOverlay.layer?.cornerRadius = cornerRadius
        borderOverlay.layer?.borderColor = palette.border.cgColor
        CATransaction.commit()
    }
}

// MARK: - Style 06 Detached Circular Hub Badge (38x38 Canvas around 28x28 Core Orb)

private final class VoiceHubLeadingBadgeNSView: NSView {
    private struct IconCacheKey: Equatable {
        let icon: HugeIcon
        let style: VoiceHubBadgeStyle
        let isError: Bool
        let isDark: Bool
    }

    var smoothedLevel: CGFloat = 0
    var debugTimeOverride: TimeInterval?

    private var currentIcon: HugeIcon = .mic01
    private var currentStyle: VoiceHubBadgeStyle = .solid
    private var currentAnimation: VoiceHubIconAnimation = .pulse
    private var currentIsError = false
    private var currentPalette: VoiceCapsulePalette = VoiceCapsulePalette.resolve(for: .light, appearance: NSAppearance(named: .aqua)!)
    private var cachedKey: IconCacheKey?
    private var cachedIconImage: NSImage?
    private var animTimer: Timer?
    private var isPressed = false

    override var isOpaque: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        layer?.masksToBounds = false
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        layer?.contentsScale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        needsDisplay = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        animTimer?.invalidate()
    }

    private var interactiveHitRect: CGRect {
        let baseSize: CGFloat = 28
        let insetX = (bounds.width - baseSize) * 0.5
        let insetY = (bounds.height - baseSize) * 0.5
        return CGRect(x: insetX, y: insetY, width: baseSize, height: baseSize).insetBy(dx: -2, dy: -2)
    }

    override func mouseDown(with event: NSEvent) {
        guard currentIsError || currentStyle != .hidden else { return }
        let pt = convert(event.locationInWindow, from: nil)
        if interactiveHitRect.contains(pt) {
            isPressed = true
            alphaValue = 0.80
        }
    }

    override func mouseUp(with event: NSEvent) {
        let wasPressed = isPressed
        isPressed = false
        alphaValue = 1.0
        guard wasPressed else { return }
        let pt = convert(event.locationInWindow, from: nil)
        guard interactiveHitRect.contains(pt) else { return }
        handleVoiceHUDPrimaryTap()
    }

    func setAnimating(_ running: Bool) {
        let shouldRun = running && !currentIsError && currentStyle != .hidden && currentAnimation != .none
        if shouldRun {
            guard animTimer == nil else { return }
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
            RunLoop.main.add(timer, forMode: .common)
            animTimer = timer
        } else {
            animTimer?.invalidate()
            animTimer = nil
        }
    }

    func update(
        hubIcon: HugeIcon,
        style: VoiceHubBadgeStyle,
        animation: VoiceHubIconAnimation,
        isError: Bool,
        palette: VoiceCapsulePalette
    ) {
        self.currentIcon = hubIcon
        self.currentStyle = style
        self.currentAnimation = animation
        self.currentIsError = isError
        self.currentPalette = palette

        let targetIcon: HugeIcon = isError ? .alertCircle : hubIcon
        let key = IconCacheKey(icon: targetIcon, style: style, isError: isError, isDark: palette.isDark)
        if key != cachedKey {
            cachedKey = key
            if isError {
                cachedIconImage = HugeIcons.tintedImage(.alertCircle, size: 13.5, color: .white)
            } else {
                switch style {
                case .solid:
                    cachedIconImage = HugeIcons.tintedImage(targetIcon, size: 13.5, color: palette.badgeInk)
                case .outline:
                    cachedIconImage = HugeIcons.tintedImage(targetIcon, size: 13.5, color: palette.ink)
                case .hidden:
                    cachedIconImage = nil
                }
            }
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard currentIsError || currentStyle != .hidden,
              let ctx = NSGraphicsContext.current?.cgContext else { return }

        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high
        NSGraphicsContext.current?.imageInterpolation = .high

        let baseSize: CGFloat = 28
        let insetX = (bounds.width - baseSize) * 0.5
        let insetY = (bounds.height - baseSize) * 0.5
        let baseRect = CGRect(x: insetX, y: insetY, width: baseSize, height: baseSize)

        if currentIsError {
            drawCoreBadge(in: baseRect, suppressOutlineStroke: false, ctx: ctx)
            return
        }

        let t = CGFloat(debugTimeOverride ?? Date.timeIntervalSinceReferenceDate)
        let level = max(0, min(1, smoothedLevel))
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        switch currentAnimation {
        case .none:
            drawCoreBadge(in: baseRect, suppressOutlineStroke: false, ctx: ctx)

        case .pulse:
            drawPulseRings(in: baseRect, t: t, level: level, ctx: ctx)
            let scale = 1.0 + 0.038 * level
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.scaleBy(x: scale, y: scale)
            ctx.translateBy(x: -center.x, y: -center.y)
            drawCoreBadge(in: baseRect, suppressOutlineStroke: false, ctx: ctx)
            ctx.restoreGState()

        case .ripple:
            drawRippleRings(in: baseRect, t: t, level: level, ctx: ctx)
            drawCoreBadge(in: baseRect, suppressOutlineStroke: false, ctx: ctx)

        case .orbit:
            let isOutline = (currentStyle == .outline)
            drawCoreBadge(in: baseRect, suppressOutlineStroke: isOutline, ctx: ctx)
            drawTaperedOrbit(in: baseRect, center: center, isOutline: isOutline, t: t, level: level, ctx: ctx)

        case .bounce:
            let u = (t * 0.96).truncatingRemainder(dividingBy: 1.0)
            let arc = pow(sin(u * .pi), 1.35)
            let lift = arc * (1.35 + 1.55 * level)
            drawBounceShadow(centerX: center.x, baseMinY: insetY, arc: arc, ctx: ctx)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: lift)
            drawCoreBadge(in: baseRect, suppressOutlineStroke: false, ctx: ctx)
            ctx.restoreGState()

        case .breathe:
            let b = pow(0.5 - 0.5 * cos(t * 1.9), 1.15)
            drawBreatheHalos(in: baseRect, b: b, ctx: ctx)
            let scale = 0.98 + 0.035 * b
            let alpha = 0.94 + 0.06 * b
            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: center.x, y: center.y)
            ctx.scaleBy(x: scale, y: scale)
            ctx.translateBy(x: -center.x, y: -center.y)
            drawCoreBadge(in: baseRect, suppressOutlineStroke: false, ctx: ctx)
            ctx.restoreGState()
        }
    }

    private func drawPulseRings(in baseRect: CGRect, t: CGFloat, level: CGFloat, ctx: CGContext) {
        let phase = (t * 0.86).truncatingRemainder(dividingBy: 1.0)
        let eased = 1.0 - pow(1.0 - phase, 2.2)
        let expand = 1.35 + 3.35 * eased
        let env = sin(phase * .pi) * pow(1.0 - phase, 0.65)
        guard env > 0.004 else { return }

        let center = CGPoint(x: baseRect.midX, y: baseRect.midY)
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let startRadius = baseRect.width * 0.45
        let endRadius = baseRect.width * 0.5 + expand
        let auraAlpha = env * (0.15 + 0.16 * level)

        ctx.saveGState()
        if let auraGradient = CGGradient(
            colorsSpace: cs,
            colors: [
                currentPalette.ink.withAlphaComponent(auraAlpha).cgColor,
                currentPalette.ink.withAlphaComponent(0.0).cgColor
            ] as CFArray,
            locations: [0.0, 1.0]
        ) {
            ctx.drawRadialGradient(
                auraGradient,
                startCenter: center,
                startRadius: startRadius,
                endCenter: center,
                endRadius: endRadius,
                options: []
            )
        }

        // Single crisp outer acoustic wavefront outside the orb silhouette
        let outerRect = baseRect.insetBy(dx: -expand, dy: -expand)
        ctx.setLineWidth(1.05 - 0.35 * eased)
        ctx.setStrokeColor(currentPalette.ink.withAlphaComponent(env * (0.28 + 0.24 * level)).cgColor)
        ctx.addPath(CGPath(ellipseIn: outerRect, transform: nil))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private func drawRippleRings(in baseRect: CGRect, t: CGFloat, level: CGFloat, ctx: CGContext) {
        for k in 0..<2 {
            let phase = (t * 0.56 + CGFloat(k) * 0.5).truncatingRemainder(dividingBy: 1.0)
            let eased = 1.0 - pow(1.0 - phase, 2.2)
            let expand = 1.25 + 3.45 * eased
            let alpha = sin(phase * .pi) * pow(1.0 - phase, 0.75) * (0.30 + 0.22 * level)
            guard alpha > 0.004 else { continue }

            let rRect = baseRect.insetBy(dx: -expand, dy: -expand)
            ctx.saveGState()
            ctx.setLineWidth(1.05 - 0.45 * eased)
            ctx.setStrokeColor(currentPalette.ink.withAlphaComponent(alpha).cgColor)
            ctx.addPath(CGPath(ellipseIn: rRect, transform: nil))
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private func drawTaperedOrbit(
        in baseRect: CGRect,
        center: CGPoint,
        isOutline: Bool,
        t: CGFloat,
        level: CGFloat,
        ctx: CGContext
    ) {
        let trackRect = isOutline
            ? baseRect.insetBy(dx: 0.5, dy: 0.5)
            : baseRect.insetBy(dx: -1.85, dy: -1.85)
        let radius = min(trackRect.width, trackRect.height) * 0.5

        ctx.saveGState()
        // Faint complete rail
        ctx.setLineWidth(isOutline ? 0.85 : 0.75)
        ctx.setStrokeColor(currentPalette.border.cgColor)
        ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2.0, clockwise: false)
        ctx.strokePath()

        // Smooth analytical tapered crescent comet tail + pilot luminescent bead
        let headAngle = .pi * 0.5 - (t * 0.68).truncatingRemainder(dividingBy: 1.0) * 2.0 * .pi
        let tailSpan = (0.28 + 0.07 * level) * 2.0 * .pi
        let tailAngle = headAngle + tailSpan
        let peakAlpha: CGFloat = isOutline ? 0.90 : 0.84

        let hx = center.x + radius * cos(headAngle)
        let hy = center.y + radius * sin(headAngle)
        let tx = center.x + radius * cos(tailAngle)
        let ty = center.y + radius * sin(tailAngle)

        let crescent = makeTaperedOrbitCrescentPath(
            center: center,
            radius: radius,
            tailAngle: tailAngle,
            headAngle: headAngle,
            maxHalfWidth: 0.78
        )
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        if let gradient = CGGradient(
            colorsSpace: cs,
            colors: [
                currentPalette.ink.withAlphaComponent(0.0).cgColor,
                currentPalette.ink.withAlphaComponent(peakAlpha * 0.35).cgColor,
                currentPalette.ink.withAlphaComponent(peakAlpha).cgColor
            ] as CFArray,
            locations: [0.0, 0.45, 1.0]
        ) {
            ctx.saveGState()
            ctx.addPath(crescent)
            ctx.clip()
            ctx.drawLinearGradient(
                gradient,
                start: CGPoint(x: tx, y: ty),
                end: CGPoint(x: hx, y: hy),
                options: [.drawsAfterEndLocation]
            )
            ctx.restoreGState()
        }

        let haloRect = CGRect(x: hx - 2.1, y: hy - 2.1, width: 4.2, height: 4.2)
        ctx.setFillColor(currentPalette.ink.withAlphaComponent(0.18).cgColor)
        ctx.fillEllipse(in: haloRect)

        let beadRect = CGRect(x: hx - 1.15, y: hy - 1.15, width: 2.3, height: 2.3)
        ctx.setFillColor(currentPalette.ink.withAlphaComponent(0.98).cgColor)
        ctx.fillEllipse(in: beadRect)
        ctx.restoreGState()
    }

    private func drawBounceShadow(centerX: CGFloat, baseMinY: CGFloat, arc: CGFloat, ctx: CGContext) {
        let shadowW = 13.5 - 5.5 * arc
        let shadowAlpha = max(0.05, 0.22 - 0.14 * arc)
        let yCenter = max(1.6, baseMinY - 2.0)

        let outerRect = CGRect(x: centerX - shadowW * 0.5, y: yCenter - 1.0, width: shadowW, height: 2.0)
        let innerW = shadowW * 0.72
        let innerRect = CGRect(x: centerX - innerW * 0.5, y: yCenter - 0.625, width: innerW, height: 1.25)

        ctx.saveGState()
        ctx.setFillColor(currentPalette.ink.withAlphaComponent(shadowAlpha * 0.45).cgColor)
        ctx.fillEllipse(in: outerRect)
        ctx.setFillColor(currentPalette.ink.withAlphaComponent(shadowAlpha).cgColor)
        ctx.fillEllipse(in: innerRect)
        ctx.restoreGState()
    }

    private func drawBreatheHalos(in baseRect: CGRect, b: CGFloat, ctx: CGContext) {
        let center = CGPoint(x: baseRect.midX, y: baseRect.midY)
        let r0 = baseRect.width * 0.44
        let rMid = r0 + 2.2 + 1.2 * b
        let rEnd = r0 + 3.8 + 1.6 * b
        let midLoc = (rMid - r0) / max(0.01, rEnd - r0)
        let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

        guard let gradient = CGGradient(
            colorsSpace: cs,
            colors: [
                currentPalette.ink.withAlphaComponent(0.18 + 0.22 * b).cgColor,
                currentPalette.ink.withAlphaComponent(0.07 + 0.11 * b).cgColor,
                currentPalette.ink.withAlphaComponent(0.0).cgColor
            ] as CFArray,
            locations: [0.0, midLoc, 1.0]
        ) else {
            return
        }

        ctx.saveGState()
        ctx.drawRadialGradient(
            gradient,
            startCenter: center,
            startRadius: r0,
            endCenter: center,
            endRadius: rEnd,
            options: []
        )
        ctx.restoreGState()
    }

    private func drawCoreBadge(
        in rect: CGRect,
        suppressOutlineStroke: Bool,
        ctx: CGContext
    ) {
        if currentIsError {
            let path = CGPath(ellipseIn: rect, transform: nil)
            ctx.setFillColor(currentPalette.errRed.cgColor)
            ctx.addPath(path)
            ctx.fillPath()
        } else {
            switch currentStyle {
            case .solid:
                drawVerticalMonochromeOrb(
                    in: rect,
                    top: currentPalette.badgeTopBg,
                    bottom: currentPalette.badgeBottomBg,
                    border: currentPalette.border,
                    borderWidth: 0,
                    ctx: ctx
                )
            case .outline:
                let fillPath = CGPath(ellipseIn: rect, transform: nil)
                ctx.setFillColor(currentPalette.capsuleBg.cgColor)
                ctx.addPath(fillPath)
                ctx.fillPath()
                if !suppressOutlineStroke {
                    let strokePath = CGPath(ellipseIn: rect.insetBy(dx: 0.5, dy: 0.5), transform: nil)
                    ctx.setLineWidth(1.0)
                    ctx.setStrokeColor(currentPalette.borderStrong.cgColor)
                    ctx.addPath(strokePath)
                    ctx.strokePath()
                }
            case .hidden:
                return
            }
        }

        if let iconImage = cachedIconImage {
            let iconSize: CGFloat = 13.5 * (rect.width / 28.0)
            let drawRect = NSRect(
                x: rect.midX - iconSize * 0.5,
                y: rect.midY - iconSize * 0.5,
                width: iconSize,
                height: iconSize
            )
            iconImage.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0, respectFlipped: true, hints: nil)
        }
    }

    private static func clockwiseCirclePath(in rect: CGRect) -> CGPath {
        let p = CGMutablePath()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) * 0.5
        p.addArc(center: center, radius: radius, startAngle: .pi * 0.5, endAngle: .pi * 0.5 - .pi * 2.0, clockwise: true)
        return p
    }
}

// MARK: - Style 04 Solo Morphing Acoustic Orb (72x72 Canvas around 36x36 Core Orb)

private final class VoiceAcousticHaloNSView: NSView {
    var smoothedLevel: CGFloat = 0
    var debugTimeOverride: TimeInterval?

    private var hubIcon: HugeIcon = .voice
    private var ringStyle: VoiceOrbRingStyle = .organic
    private var showProgressSpinner = false
    private var currentPalette: VoiceCapsulePalette = VoiceCapsulePalette.resolve(for: .light, appearance: NSAppearance(named: .aqua)!)
    private var cachedIconKey: String = ""
    private var cachedIconImage: NSImage?
    private var animTimer: Timer?
    private var isPressed = false

    override var isOpaque: Bool { false }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        layer?.masksToBounds = false
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        layer?.contentsScale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        needsDisplay = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        animTimer?.invalidate()
    }

    private var hitCircleRect: CGRect {
        let size: CGFloat = 36
        return CGRect(x: (bounds.width - size) * 0.5, y: (bounds.height - size) * 0.5, width: size, height: size).insetBy(dx: -4, dy: -4)
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        if hitCircleRect.contains(pt) {
            isPressed = true
            alphaValue = 0.82
        }
    }

    override func mouseUp(with event: NSEvent) {
        let wasPressed = isPressed
        isPressed = false
        alphaValue = 1.0
        guard wasPressed else { return }
        let pt = convert(event.locationInWindow, from: nil)
        if hitCircleRect.contains(pt) {
            handleVoiceHUDPrimaryTap()
        }
    }

    func setAnimating(_ running: Bool) {
        if running {
            guard animTimer == nil else { return }
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
            RunLoop.main.add(timer, forMode: .common)
            animTimer = timer
        } else {
            animTimer?.invalidate()
            animTimer = nil
        }
    }

    func update(
        hubIcon: HugeIcon,
        ringStyle: VoiceOrbRingStyle,
        showProgressSpinner: Bool,
        palette: VoiceCapsulePalette
    ) {
        self.hubIcon = hubIcon
        self.ringStyle = ringStyle
        self.showProgressSpinner = showProgressSpinner
        self.currentPalette = palette

        let key = "\(hubIcon.rawValue):\(palette.isDark)"
        if key != cachedIconKey {
            cachedIconKey = key
            cachedIconImage = HugeIcons.tintedImage(hubIcon, size: 15.0, color: palette.badgeInk)
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high
        NSGraphicsContext.current?.imageInterpolation = .high

        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let t = CGFloat(debugTimeOverride ?? Date.timeIntervalSinceReferenceDate)
        let rms = showProgressSpinner ? 0.12 : max(0.08, min(0.95, smoothedLevel))
        let ink = currentPalette.ink

        if showProgressSpinner {
            let trackR: CGFloat = 21.5
            ctx.saveGState()
            ctx.setLineWidth(1.4)
            ctx.setStrokeColor(ink.withAlphaComponent(0.16).cgColor)
            ctx.addArc(center: center, radius: trackR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
            ctx.strokePath()

            let phase = (t / 0.85).truncatingRemainder(dividingBy: 1.0)
            let start = -phase * 2.0 * .pi
            let end = start - 0.36 * 2.0 * .pi
            ctx.setLineCap(.round)
            ctx.setStrokeColor(ink.withAlphaComponent(0.85).cgColor)
            ctx.addArc(center: center, radius: trackR, startAngle: start, endAngle: end, clockwise: true)
            ctx.strokePath()
            ctx.restoreGState()
        } else {
            switch ringStyle {
            case .concentric:
                for k in 0..<3 {
                    let phase = (t * 0.62 + CGFloat(k) / 3.0).truncatingRemainder(dividingBy: 1.0)
                    let eased = 1.0 - pow(1.0 - phase, 2.3)
                    let radius = 19.0 + eased * 13.5
                    let fadeIn = min(1.0, phase / 0.16)
                    let alpha = fadeIn * pow(1.0 - phase, 1.4) * (0.28 + 0.30 * rms)
                    guard alpha > 0.004 else { continue }
                    ctx.saveGState()
                    ctx.setLineWidth(1.10 - 0.60 * eased)
                    ctx.setStrokeColor(ink.withAlphaComponent(alpha).cgColor)
                    ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            case .organic:
                let layerAlphas: [CGFloat] = [0.36, 0.20, 0.09]
                let layerWidths: [CGFloat] = [1.10, 0.85, 0.65]
                for layer in 0..<3 {
                    let baseR: CGFloat = 20.5 + CGFloat(layer) * 4.2 + rms * 3.0
                    let path = CGMutablePath()
                    let pts = 120
                    for i in 0...pts {
                        let a = (CGFloat(i) / CGFloat(pts)) * .pi * 2.0
                        let wobble = sin(a * 3.0 + t * 3.8 + CGFloat(layer) * 0.9) * (1.15 * rms + 0.42)
                            + cos(a * 5.0 - t * 2.7 + CGFloat(layer) * 0.5) * (0.68 * rms)
                        let r = baseR + wobble
                        let pt = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
                        if i == 0 {
                            path.move(to: pt)
                        } else {
                            path.addLine(to: pt)
                        }
                    }
                    path.closeSubpath()
                    ctx.saveGState()
                    ctx.setLineJoin(.round)
                    ctx.setLineWidth(layerWidths[layer])
                    ctx.setStrokeColor(ink.withAlphaComponent(layerAlphas[layer]).cgColor)
                    ctx.addPath(path)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }
        }

        let coreSize: CGFloat = 36.0
        let coreRect = CGRect(
            x: center.x - coreSize * 0.5,
            y: center.y - coreSize * 0.5,
            width: coreSize,
            height: coreSize
        )
        drawVerticalMonochromeOrb(
            in: coreRect,
            top: currentPalette.badgeTopBg,
            bottom: currentPalette.badgeBottomBg,
            border: currentPalette.border,
            borderWidth: 0,
            ctx: ctx
        )

        if let iconImage = cachedIconImage {
            let iconSize: CGFloat = 15.0
            let drawRect = NSRect(
                x: coreRect.midX - iconSize * 0.5,
                y: coreRect.midY - iconSize * 0.5,
                width: iconSize,
                height: iconSize
            )
            iconImage.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0, respectFlipped: true, hints: nil)
        }
    }
}

// MARK: - Inline Lead Badge (03 Plain Icon / 04 24pt Embedded Core Orb)

private final class VoiceInlineOrbBadgeNSView: NSView {
    enum Mode {
        case plainIcon
        case orbCore
    }

    var mode: Mode = .plainIcon
    var isError: Bool = false
    private var icon: HugeIcon = .mic01
    private var palette: VoiceCapsulePalette = VoiceCapsulePalette.resolve(for: .light, appearance: NSAppearance(named: .aqua)!)
    private var cachedKey: String = ""
    private var cachedImage: NSImage?
    private var isPressed = false

    override var isOpaque: Bool { false }

    override func mouseDown(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) {
            isPressed = true
            alphaValue = 0.76
        }
    }

    override func mouseUp(with event: NSEvent) {
        let wasPressed = isPressed
        isPressed = false
        alphaValue = 1.0
        guard wasPressed else { return }
        if bounds.contains(convert(event.locationInWindow, from: nil)) {
            handleVoiceHUDPrimaryTap()
        }
    }

    func update(mode: Mode, hubIcon: HugeIcon, isError: Bool, palette: VoiceCapsulePalette) {
        self.mode = mode
        self.icon = hubIcon
        self.isError = isError
        self.palette = palette

        let targetIcon: HugeIcon = isError ? .alertCircle : hubIcon
        let color: NSColor
        switch mode {
        case .orbCore:
            color = isError ? .white : palette.badgeInk
        case .plainIcon:
            color = isError ? palette.errRed : palette.ink
        }
        let iconSize: CGFloat = (mode == .orbCore) ? 12.5 : (isError ? 14.0 : 13.0)
        let key = "\(mode):\(targetIcon.rawValue):\(isError):\(palette.isDark):\(iconSize)"
        if key != cachedKey {
            cachedKey = key
            cachedImage = HugeIcons.tintedImage(targetIcon, size: iconSize, color: color)
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high
        NSGraphicsContext.current?.imageInterpolation = .high

        if mode == .orbCore {
            let side = min(bounds.width, bounds.height)
            let rect = CGRect(
                x: bounds.midX - side * 0.5,
                y: bounds.midY - side * 0.5,
                width: side,
                height: side
            )
            if isError {
                ctx.setFillColor(palette.errRed.cgColor)
                ctx.addPath(CGPath(ellipseIn: rect, transform: nil))
                ctx.fillPath()
            } else {
                drawVerticalMonochromeOrb(
                    in: rect,
                    top: palette.badgeTopBg,
                    bottom: palette.badgeBottomBg,
                    border: palette.border,
                    borderWidth: 0,
                    ctx: ctx
                )
            }
        }

        if let cachedImage {
            let iconSize: CGFloat = (mode == .orbCore) ? 12.5 : (isError ? 14.0 : 13.0)
            let drawRect = NSRect(
                x: bounds.midX - iconSize * 0.5,
                y: bounds.midY - iconSize * 0.5,
                width: iconSize,
                height: iconSize
            )
            cachedImage.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0, respectFlipped: true, hints: nil)
        }
    }
}

// MARK: - Style 03 Breathing Monochrome Dot

private final class VoiceBreathingDotNSView: NSView {
    var dotColor: NSColor = .labelColor
    var debugTimeOverride: TimeInterval?
    private var animTimer: Timer?

    override var isOpaque: Bool { false }

    func setAnimating(_ running: Bool) {
        if running {
            guard animTimer == nil else { return }
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
            RunLoop.main.add(timer, forMode: .common)
            animTimer = timer
        } else {
            animTimer?.invalidate()
            animTimer = nil
        }
    }

    deinit {
        animTimer?.invalidate()
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let t = CGFloat(debugTimeOverride ?? Date.timeIntervalSinceReferenceDate)
        let b = 0.5 + 0.5 * sin(t * (2.0 * .pi / 1.3))
        let scale = 0.90 + 0.20 * b
        let alpha = 0.45 + 0.55 * b
        let baseSize = min(bounds.width, bounds.height) * 0.90
        let side = baseSize * scale
        let rect = CGRect(x: bounds.midX - side * 0.5, y: bounds.midY - side * 0.5, width: side, height: side)

        ctx.saveGState()
        ctx.setFillColor(dotColor.withAlphaComponent(alpha).cgColor)
        ctx.addPath(CGPath(ellipseIn: rect, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()
    }
}

// MARK: - Discrete Symmetric Multi-Band Acoustic Bars (Matches JS Prototype Physics 1:1)

private final class VoiceDiscreteBarsNSView: NSView {
    var smoothedLevel: CGFloat = 0.45
    var debugTimeOverride: TimeInterval?

    var barCount: Int = 9
    var bandOffset: Int = 1
    var barWidth: CGFloat = 2.0
    var barGap: CGFloat = 2.0
    var minBarHeight: CGFloat = 3.0
    var maxAddHeight: CGFloat = 10.0
    var barOpacity: CGFloat = 0.84
    var showLeadingDivider: Bool = false
    var barColor: NSColor = .labelColor
    var dividerColor: NSColor = .separatorColor

    private var animTimer: Timer?

    override var isOpaque: Bool { false }

    func preferredSize(height: CGFloat) -> NSSize {
        let barsW = CGFloat(barCount) * barWidth + CGFloat(max(0, barCount - 1)) * barGap
        let divW: CGFloat = showLeadingDivider ? 4.0 : 0.0
        return NSSize(width: ceil(barsW + divW), height: height)
    }

    func setAnimating(_ running: Bool) {
        if running {
            guard animTimer == nil else { return }
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
            RunLoop.main.add(timer, forMode: .common)
            animTimer = timer
        } else {
            animTimer?.invalidate()
            animTimer = nil
        }
    }

    deinit {
        animTimer?.invalidate()
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext, barCount > 0 else { return }

        let t = CGFloat(debugTimeOverride ?? Date.timeIntervalSinceReferenceDate)
        let rms = max(0.08, min(0.95, smoothedLevel))

        var x: CGFloat = 0
        if showLeadingDivider {
            let divH = min(bounds.height, 10.0)
            let divRect = CGRect(x: 0, y: (bounds.height - divH) * 0.5, width: 1.0, height: divH)
            ctx.setFillColor(dividerColor.cgColor)
            ctx.fill(divRect)
            x = 4.0
        }

        ctx.saveGState()
        ctx.setFillColor(barColor.withAlphaComponent(barOpacity).cgColor)

        for k in 0..<barCount {
            let bandIdx = min(10, max(0, bandOffset + k))
            let symDist = abs(CGFloat(bandIdx) - 5.0) / 5.0
            let envelope = 1.0 - 0.52 * symDist * symDist
            let osc = 0.55 + 0.45 * sin(t * (6.2 + CGFloat(bandIdx) * 0.45) + CGFloat(bandIdx) * 0.9)
            let val = max(0.14, min(1.0, (0.32 + 0.68 * rms) * envelope * osc))
            let barH = min(bounds.height, minBarHeight + val * maxAddHeight)
            let barRect = CGRect(
                x: x + CGFloat(k) * (barWidth + barGap),
                y: (bounds.height - barH) * 0.5,
                width: barWidth,
                height: barH
            )
            let radius = barWidth * 0.5
            ctx.addPath(CGPath(roundedRect: barRect, cornerWidth: radius, cornerHeight: radius, transform: nil))
            ctx.fillPath()
        }

        ctx.restoreGState()
    }
}

// MARK: - Smooth Rounded Dual-Crest Waveform View (Style 06 .crest Mode)

private final class VoiceWaveNSView: NSView {
    var smoothedLevel: CGFloat = 0
    var debugTimeOverride: TimeInterval?
    var waveRGB: (CGFloat, CGFloat, CGFloat) = (0.067, 0.067, 0.078)
    private var animTimer: Timer?

    override var isOpaque: Bool { false }

    func setAnimating(_ running: Bool) {
        if running {
            guard animTimer == nil else { return }
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
            RunLoop.main.add(timer, forMode: .common)
            animTimer = timer
        } else {
            animTimer?.invalidate()
            animTimer = nil
        }
    }

    deinit {
        animTimer?.invalidate()
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let t = CGFloat(debugTimeOverride ?? Date.timeIntervalSinceReferenceDate)
        let insetX: CGFloat = 1.5
        let w = max(10, bounds.width - insetX * 2)
        let midY = bounds.height * 0.5
        let clamped = max(0, min(1, smoothedLevel))
        let amp = min(bounds.height * 0.34, 2.2 + 2.4 * clamped)

        let path = CGMutablePath()
        let steps = 48
        for i in 0...steps {
            let u = CGFloat(i) / CGFloat(steps)
            let x = insetX + u * w
            let y: CGFloat
            if u <= 0.85 {
                let s = u / 0.85
                let edge: CGFloat = 0.12
                let env: CGFloat
                if s < edge {
                    env = 0.5 - 0.5 * cos(.pi * s / edge)
                } else if s > 1.0 - edge {
                    env = 0.5 - 0.5 * cos(.pi * (1.0 - s) / edge)
                } else {
                    env = 1.0
                }
                let wave = sin(s * 3.0 * .pi - t * 4.6)
                y = midY + amp * env * wave
            } else {
                y = midY
            }
            let pt = CGPoint(x: x, y: y)
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }

        ctx.saveGState()
        ctx.setLineWidth(1.95)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setStrokeColor(
            NSColor(srgbRed: waveRGB.0, green: waveRGB.1, blue: waveRGB.2, alpha: 0.80).cgColor
        )
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }
}

// MARK: - Live Recognized Single-Line Transcript View (Tail-Following + Left Edge Fade)

private final class VoiceLiveTranscriptNSView: NSView {
    var text: String = "" {
        didSet {
            if oldValue != text {
                needsDisplay = true
            }
        }
    }
    var textColor: NSColor = .labelColor {
        didSet {
            if oldValue != textColor {
                needsDisplay = true
            }
        }
    }
    var font: NSFont = .systemFont(ofSize: 12.0, weight: .medium) {
        didSet {
            if oldValue != font {
                needsDisplay = true
            }
        }
    }

    override var isOpaque: Bool { false }

    private func attributedString() -> NSAttributedString {
        NSAttributedString(
            string: text,
            attributes: [
                .font: font,
                .foregroundColor: textColor
            ]
        )
    }

    func preferredWidth(minWidth: CGFloat = 34, maxWidth: CGFloat = 214) -> CGFloat {
        guard !text.isEmpty else { return minWidth }
        let w = ceil(attributedString().size().width)
        return min(maxWidth, max(minWidth, w))
    }

    override func draw(_ dirtyRect: NSRect) {
        guard !text.isEmpty, let ctx = NSGraphicsContext.current?.cgContext else { return }

        let attr = attributedString()
        let textSize = attr.size()
        let drawY = round((bounds.height - textSize.height) * 0.5)
        let measuredW = ceil(textSize.width)
        let needsFade = measuredW > bounds.width + 0.5

        ctx.saveGState()
        ctx.clip(to: bounds)

        if !needsFade {
            let drawX: CGFloat = 0
            attr.draw(at: NSPoint(x: drawX, y: drawY))
        } else {
            ctx.beginTransparencyLayer(in: bounds, auxiliaryInfo: nil)
            let drawX = bounds.width - measuredW
            attr.draw(at: NSPoint(x: drawX, y: drawY))

            let fadeW = min(18.0, bounds.width * 0.35)
            let fadeStop = min(0.95, fadeW / max(1.0, bounds.width))
            let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(
                colorsSpace: cs,
                colors: [
                    NSColor.white.withAlphaComponent(0.0).cgColor,
                    NSColor.white.withAlphaComponent(1.0).cgColor,
                    NSColor.white.withAlphaComponent(1.0).cgColor
                ] as CFArray,
                locations: [0.0, fadeStop, 1.0]
            ) {
                ctx.saveGState()
                ctx.setBlendMode(.destinationIn)
                ctx.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: bounds.midY),
                    end: CGPoint(x: bounds.width, y: bounds.midY),
                    options: []
                )
                ctx.restoreGState()
            }
            ctx.endTransparencyLayer()
        }

        ctx.restoreGState()
    }
}

// MARK: - Monochrome Spinner View

private final class VoiceSpinnerNSView: NSView {
    var lineWidth: CGFloat = 1.6
    var strokeInk: NSColor = .labelColor
    var trackInk: NSColor = NSColor.labelColor.withAlphaComponent(0.16)
    private var animTimer: Timer?

    override var isOpaque: Bool { false }

    func setAnimating(_ running: Bool) {
        if running {
            guard animTimer == nil else { return }
            let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
                self?.needsDisplay = true
            }
            RunLoop.main.add(timer, forMode: .common)
            animTimer = timer
        } else {
            animTimer?.invalidate()
            animTimer = nil
        }
    }

    deinit {
        animTimer?.invalidate()
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let radius = (min(bounds.width, bounds.height) - lineWidth) * 0.5
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setStrokeColor(trackInk.cgColor)
        ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
        ctx.strokePath()

        let phase = Date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 0.85) / 0.85
        let startAngle = CGFloat(-phase * 2.0 * .pi)
        let endAngle = startAngle - CGFloat(0.36 * 2.0 * .pi)
        ctx.setStrokeColor(strokeInk.cgColor)
        ctx.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
        ctx.strokePath()
    }
}

// MARK: - Custom NSView Interactive Controls

private final class VoiceCircleControl: NSView {
    private let iconView = NSImageView()
    private var trackingAreaRef: NSTrackingArea?

    var iconSize: CGFloat = 10.5
    var onAction: (() -> Void)?
    var fillColor: NSColor = .clear { didSet { applyAppearance() } }
    var hoverFillColor: NSColor = .clear { didSet { applyAppearance() } }
    var borderColor: NSColor = .clear { didSet { applyAppearance() } }

    private var isHovered = false
    private var isPressed = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerCurve = .circular
        layer?.cornerRadius = frameRect.height * 0.5
        layer?.masksToBounds = true

        iconView.autoresizingMask = []
        iconView.imageScaling = .scaleProportionallyDown
        addSubview(iconView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setIcon(_ icon: HugeIcon, size: CGFloat, color: NSColor) {
        iconSize = size
        iconView.image = HugeIcons.tintedImage(icon, size: size, color: color)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        layer?.cornerCurve = .circular
        layer?.cornerRadius = bounds.height * 0.5
        iconView.frame = NSRect(
            x: (bounds.width - iconSize) * 0.5,
            y: (bounds.height - iconSize) * 0.5,
            width: iconSize,
            height: iconSize
        )
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        applyAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        isPressed = false
        applyAppearance()
    }

    override func mouseDown(with event: NSEvent) {
        isPressed = true
        applyAppearance()
    }

    override func mouseUp(with event: NSEvent) {
        let local = convert(event.locationInWindow, from: nil)
        let inside = bounds.contains(local)
        isPressed = false
        applyAppearance()
        if inside {
            onAction?()
        }
    }

    private func applyAppearance() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let effectiveFill: NSColor
        if isHovered && hoverFillColor != .clear {
            effectiveFill = hoverFillColor
        } else if fillColor != .clear {
            effectiveFill = fillColor
        } else {
            effectiveFill = .clear
        }
        layer?.backgroundColor = effectiveFill.cgColor
        layer?.borderColor = borderColor.cgColor
        layer?.borderWidth = borderColor == .clear ? 0 : 0.85
        layer?.opacity = isPressed ? 0.72 : 1.0
        CATransaction.commit()
    }
}

private final class VoicePillControl: NSView {
    private let iconView = NSImageView()
    private let labelField = NSTextField(labelWithString: "")
    private var trackingAreaRef: NSTrackingArea?

    var onAction: (() -> Void)?
    var iconSize: CGFloat = 12
    var horizontalPadding: CGFloat = 8
    var iconTextGap: CGFloat = 5

    private var baseBackground: NSColor = .clear
    private var hoverBackground: NSColor = .clear
    private var borderColor: NSColor = .clear
    private var cornerRadius: CGFloat = 10
    private var isHovered = false
    private var isPressed = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true

        iconView.autoresizingMask = []
        iconView.imageScaling = .scaleProportionallyDown
        addSubview(iconView)

        labelField.autoresizingMask = []
        labelField.lineBreakMode = .byTruncatingTail
        labelField.maximumNumberOfLines = 1
        addSubview(labelField)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        title text: String,
        icon: HugeIcon?,
        font: NSFont,
        foreground: NSColor,
        background: NSColor,
        hoverBackground: NSColor,
        border: NSColor,
        cornerRadius: CGFloat
    ) {
        self.baseBackground = background
        self.hoverBackground = hoverBackground
        self.borderColor = border
        self.cornerRadius = cornerRadius

        labelField.stringValue = text
        labelField.font = font
        labelField.textColor = foreground
        if let icon {
            iconView.isHidden = false
            iconView.image = HugeIcons.tintedImage(icon, size: iconSize, color: foreground)
        } else {
            iconView.isHidden = true
            iconView.image = nil
        }
        applyAppearance()
        needsLayout = true
    }

    func preferredSize(height: CGFloat) -> NSSize {
        let textW = ceil(labelField.fittingSize.width)
        let iconW: CGFloat = iconView.isHidden ? 0 : (iconSize + iconTextGap)
        return NSSize(width: horizontalPadding * 2 + iconW + textW, height: height)
    }

    override func layout() {
        super.layout()
        let isCircular = cornerRadius >= bounds.height * 0.45
        layer?.cornerCurve = isCircular ? .circular : .continuous
        layer?.cornerRadius = cornerRadius

        let midY = bounds.height * 0.5
        var x = horizontalPadding
        if !iconView.isHidden {
            iconView.frame = NSRect(
                x: x,
                y: midY - iconSize * 0.5,
                width: iconSize,
                height: iconSize
            )
            x += iconSize + iconTextGap
        }
        let labelSize = labelField.fittingSize
        let labelW = min(ceil(labelSize.width), max(10, bounds.width - x - horizontalPadding))
        labelField.frame = NSRect(
            x: x,
            y: midY - labelSize.height * 0.5,
            width: labelW,
            height: ceil(labelSize.height)
        )
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        applyAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        isPressed = false
        applyAppearance()
    }

    override func mouseDown(with event: NSEvent) {
        isPressed = true
        applyAppearance()
    }

    override func mouseUp(with event: NSEvent) {
        let local = convert(event.locationInWindow, from: nil)
        let inside = bounds.contains(local)
        isPressed = false
        applyAppearance()
        if inside {
            onAction?()
        }
    }

    private func applyAppearance() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let effectiveFill = (baseBackground == .clear && isHovered) ? hoverBackground : baseBackground
        layer?.backgroundColor = effectiveFill.cgColor
        layer?.borderColor = borderColor.cgColor
        layer?.borderWidth = borderColor == .clear ? 0 : 1.0
        layer?.opacity = isPressed ? 0.78 : 1.0
        CATransaction.commit()
    }
}

// MARK: - Unified Capsule Content View (Supports 06 SplitPro, 03 MonolithBar, 04 MorphingOrb)

private final class VoicePillContentNSView: NSView {
    let inlineLeadView = VoiceInlineOrbBadgeNSView(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
    let breathingDotView = VoiceBreathingDotNSView(frame: NSRect(x: 0, y: 0, width: 7, height: 7))

    let discreteWaveView = VoiceDiscreteBarsNSView(frame: NSRect(x: 0, y: 0, width: 36, height: 14))
    let waveView = VoiceWaveNSView(frame: NSRect(x: 0, y: 0, width: 34, height: 14))
    let transcriptView = VoiceLiveTranscriptNSView(frame: NSRect(x: 0, y: 0, width: 120, height: 17))
    let tailBarsView = VoiceDiscreteBarsNSView(frame: NSRect(x: 0, y: 0, width: 13, height: 10))

    private let waitSpinner = VoiceSpinnerNSView(frame: NSRect(x: 0, y: 0, width: 11, height: 11))
    private let waitLabel = NSTextField(labelWithString: "准备中…")

    private let errorLabel = NSTextField(labelWithString: "")
    private let fixControl = VoicePillControl(frame: NSRect(x: 0, y: 0, width: 58, height: 20))
    private let cancelControl = VoiceCircleControl(frame: NSRect(x: 0, y: 0, width: 18, height: 18))

    private var smoothedLevel: CGFloat = 0.45
    private var trackingAreaRef: NSTrackingArea?
    private var isPillHovered = false
    private var isStandbyIdleBar = false
    private var isErrorActive = false
    private var isRecognizingTail = false
    private var activeStyle: VoiceHubCapsuleStyle = .splitPro
    private var activeLeadStyle: VoiceMonolithLeadStyle = .icon
    private var showTailWave = false
    private var currentPalette: VoiceCapsulePalette = VoiceCapsulePalette.resolve(for: .light, appearance: NSAppearance(named: .aqua)!)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        cancelControl.toolTip = "取消"
        cancelControl.onAction = {
            VoiceInputManager.shared.cancelSession()
        }

        waitLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        waitLabel.lineBreakMode = .byTruncatingTail
        waitSpinner.lineWidth = 1.6

        errorLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        errorLabel.lineBreakMode = .byTruncatingTail
        errorLabel.maximumNumberOfLines = 1

        fixControl.horizontalPadding = 8
        fixControl.onAction = {
            VoiceInputManager.shared.openVoiceSettingsForFix()
        }

        for sub in [
            inlineLeadView,
            breathingDotView,
            discreteWaveView,
            waveView,
            transcriptView,
            tailBarsView,
            waitSpinner,
            waitLabel,
            errorLabel,
            fixControl,
            cancelControl
        ] as [NSView] {
            sub.autoresizingMask = []
            addSubview(sub)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isPillHovered = true
        updateCancelVisibility()
    }

    override func mouseExited(with event: NSEvent) {
        isPillHovered = false
        updateCancelVisibility()
    }

    override func mouseUp(with event: NSEvent) {
        if isStandbyIdleBar && bounds.contains(convert(event.locationInWindow, from: nil)) {
            VoiceInputManager.shared.toggleTapRecording()
            return
        }
        super.mouseUp(with: event)
    }

    func setVerificationTimeOverride(_ time: TimeInterval?) {
        waveView.debugTimeOverride = time
        discreteWaveView.debugTimeOverride = time
        tailBarsView.debugTimeOverride = time
        breathingDotView.debugTimeOverride = time
    }

    func updateAudioLevel(_ raw: Float) {
        let v = CGFloat(raw)
        smoothedLevel = v > smoothedLevel
            ? (smoothedLevel * 0.30 + v * 0.70)
            : (smoothedLevel * 0.85 + v * 0.15)
        waveView.smoothedLevel = smoothedLevel
        discreteWaveView.smoothedLevel = smoothedLevel
        tailBarsView.smoothedLevel = smoothedLevel
    }

    func setAnimating(_ visibleHUD: Bool, manager: VoiceInputManager) {
        let isActiveSession = visibleHUD && !isStandbyIdleBar && (manager.isRecording || manager.isRecognizing || manager.isPreviewDemo)
        waveView.setAnimating(isActiveSession && !waveView.isHidden)
        discreteWaveView.setAnimating(isActiveSession && !discreteWaveView.isHidden)
        tailBarsView.setAnimating(isActiveSession && !tailBarsView.isHidden)
        breathingDotView.setAnimating(isActiveSession && !breathingDotView.isHidden)
        waitSpinner.setAnimating(visibleHUD && !waitSpinner.isHidden)
    }

    private func updateCancelVisibility() {
        let showCancel = isErrorActive || (!isStandbyIdleBar && isPillHovered)
        cancelControl.isHidden = !showCancel
        if isErrorActive {
            cancelControl.fillColor = .clear
            cancelControl.hoverFillColor = currentPalette.hoverBg
            cancelControl.borderColor = .clear
        } else {
            cancelControl.fillColor = currentPalette.capsuleBg
            cancelControl.hoverFillColor = currentPalette.isDark
                ? NSColor(srgbRed: 0.22, green: 0.22, blue: 0.24, alpha: 0.98)
                : NSColor(srgbRed: 0.92, green: 0.92, blue: 0.94, alpha: 0.98)
            cancelControl.borderColor = currentPalette.border
        }
        cancelControl.setIcon(.cancel01, size: 10.5, color: currentPalette.muted)
        needsLayout = true
    }

    func refresh(
        from manager: VoiceInputManager,
        config: VoiceHUDRenderConfig,
        standbyIdleBar: Bool,
        palette: VoiceCapsulePalette
    ) {
        self.currentPalette = palette
        self.activeStyle = config.style
        self.activeLeadStyle = config.monolithLeadStyle
        self.isStandbyIdleBar = standbyIdleBar

        if standbyIdleBar {
            inlineLeadView.isHidden = true
            breathingDotView.isHidden = true
            discreteWaveView.isHidden = true
            waveView.isHidden = true
            transcriptView.isHidden = true
            tailBarsView.isHidden = true
            waitSpinner.isHidden = true
            waitLabel.isHidden = true
            errorLabel.isHidden = true
            fixControl.isHidden = true
            isErrorActive = false
            isRecognizingTail = false
            showTailWave = false
            updateCancelVisibility()
            needsLayout = true
            layoutSubtreeIfNeeded()
            return
        }

        let showError = manager.isErrorState
        let showWarmup = !showError && manager.isRecording && !manager.isMicReady
        let showLiveText = !showError && !showWarmup && !manager.liveText.isEmpty
        let showRecognizingOnly = !showError && !showWarmup && manager.liveText.isEmpty && manager.isRecognizing
        let showWaitRow = showWarmup || showRecognizingOnly
        let showWave = !showError && !showWarmup && !showLiveText && !showRecognizingOnly

        isErrorActive = showError
        isRecognizingTail = showLiveText && manager.isRecognizing
        showTailWave = (config.style == .splitPro) && showLiveText && !manager.isRecognizing && config.tailWaveEnabled

        let audioVal = max(0.10, CGFloat(manager.audioLevel))

        // 1. Lead glyph (only for Style 03 Monolith and Style 04 MorphingOrb)
        switch config.style {
        case .splitPro:
            inlineLeadView.isHidden = true
            breathingDotView.isHidden = true
        case .monolithBar:
            if showWaitRow {
                inlineLeadView.isHidden = true
                breathingDotView.isHidden = true
            } else if showError || config.monolithLeadStyle == .icon {
                inlineLeadView.isHidden = false
                breathingDotView.isHidden = true
                inlineLeadView.update(mode: .plainIcon, hubIcon: config.hubIcon, isError: showError, palette: palette)
            } else {
                inlineLeadView.isHidden = true
                breathingDotView.isHidden = false
                breathingDotView.dotColor = palette.ink
            }
        case .morphingOrb:
            breathingDotView.isHidden = true
            if showError || showLiveText {
                inlineLeadView.isHidden = false
                inlineLeadView.update(mode: .orbCore, hubIcon: config.hubIcon, isError: showError, palette: palette)
            } else {
                inlineLeadView.isHidden = true
            }
        }

        // 2. Waveform view (Listening state)
        let showDiscreteBars: Bool
        let showCrestCurve: Bool
        switch config.style {
        case .splitPro:
            showDiscreteBars = showWave && (config.waveStyle == .bars)
            showCrestCurve = showWave && (config.waveStyle == .crest)
            discreteWaveView.barCount = 9
            discreteWaveView.bandOffset = 1
            discreteWaveView.barWidth = 2.0
            discreteWaveView.barGap = 2.0
            discreteWaveView.minBarHeight = 3.0
            discreteWaveView.maxAddHeight = 10.0
            discreteWaveView.showLeadingDivider = false
        case .monolithBar:
            showDiscreteBars = showWave
            showCrestCurve = false
            discreteWaveView.barCount = 11
            discreteWaveView.bandOffset = 0
            discreteWaveView.barWidth = 1.8
            discreteWaveView.barGap = 1.6
            discreteWaveView.minBarHeight = 3.0
            discreteWaveView.maxAddHeight = 11.0
            discreteWaveView.showLeadingDivider = false
        case .morphingOrb:
            showDiscreteBars = false
            showCrestCurve = false
        }

        discreteWaveView.isHidden = !showDiscreteBars
        discreteWaveView.smoothedLevel = audioVal
        discreteWaveView.barColor = palette.ink

        waveView.isHidden = !showCrestCurve
        waveView.smoothedLevel = audioVal
        waveView.waveRGB = palette.waveRGB

        // 3. Recognized live transcript
        transcriptView.isHidden = !showLiveText
        transcriptView.text = showLiveText ? manager.liveText : ""
        transcriptView.textColor = palette.ink
        switch config.style {
        case .splitPro, .monolithBar:
            transcriptView.font = .systemFont(ofSize: 12.0, weight: .medium)
        case .morphingOrb:
            transcriptView.font = .systemFont(ofSize: 12.5, weight: .medium)
        }

        // 4. Style 06 trailing micro-bars during streaming speech
        tailBarsView.isHidden = !showTailWave
        if showTailWave {
            tailBarsView.barCount = 3
            tailBarsView.bandOffset = 4
            tailBarsView.barWidth = 1.8
            tailBarsView.barGap = 1.8
            tailBarsView.minBarHeight = 2.5
            tailBarsView.maxAddHeight = 7.0
            tailBarsView.showLeadingDivider = true
            tailBarsView.barColor = palette.muted
            tailBarsView.dividerColor = palette.border
            tailBarsView.smoothedLevel = audioVal
        }

        // 5. Wait spinner & label
        let showSpinner = showWaitRow || (showLiveText && manager.isRecognizing)
        waitSpinner.isHidden = !showSpinner
        waitSpinner.strokeInk = palette.ink
        waitSpinner.trackInk = palette.border

        waitLabel.isHidden = !showWaitRow
        if showWarmup {
            waitLabel.stringValue = "准备中…"
            waitLabel.textColor = palette.ink
        } else if showRecognizingOnly {
            waitLabel.stringValue = "识别中…"
            waitLabel.textColor = palette.muted
        }

        // 6. Error message & "去设置" chip
        errorLabel.isHidden = !showError
        errorLabel.textColor = palette.errRed
        errorLabel.stringValue = showError ? (manager.statusText.isEmpty ? "语音识别出现异常" : manager.statusText) : ""

        fixControl.isHidden = !showError
        if showError {
            fixControl.configure(
                title: "去设置",
                icon: nil,
                font: .systemFont(ofSize: 10.5, weight: .semibold),
                foreground: .white,
                background: palette.errRed,
                hoverBackground: palette.errRed,
                border: .clear,
                cornerRadius: 10
            )
        }

        updateCancelVisibility()
        needsLayout = true
        layoutSubtreeIfNeeded()
    }

    func preferredSize() -> NSSize {
        if isStandbyIdleBar {
            return NSSize(width: 42, height: 5)
        }

        let height: CGFloat
        switch activeStyle {
        case .splitPro:
            height = 28
        case .monolithBar:
            height = isErrorActive ? 28 : 26
        case .morphingOrb:
            height = 32
        }

        if !errorLabel.isHidden {
            let leadSpan: CGFloat
            switch activeStyle {
            case .splitPro: leadSpan = 11
            case .monolithBar: leadSpan = 10 + 14 + 6
            case .morphingOrb: leadSpan = 4 + 24 + 8
            }
            let errW = min(172, ceil(errorLabel.fittingSize.width))
            let fixW = ceil(fixControl.preferredSize(height: 20).width)
            let w = leadSpan + errW + 7 + fixW + 4 + 18 + 8
            return NSSize(width: max(96, w), height: height)
        }

        if !waitLabel.isHidden {
            let waitW = ceil(waitLabel.fittingSize.width)
            let w = 10 + 11 + 6 + waitW + 11
            return NSSize(width: max(68, w), height: height)
        }

        if !transcriptView.isHidden {
            switch activeStyle {
            case .splitPro:
                let textW = transcriptView.preferredWidth(minWidth: 34, maxWidth: 212)
                let tailExtra: CGFloat = isRecognizingTail ? 29 : (showTailWave ? 31 : 12)
                let w = min(264, max(78, 12 + textW + tailExtra))
                return NSSize(width: w, height: height)

            case .monolithBar:
                let textW = transcriptView.preferredWidth(minWidth: 42, maxWidth: 214)
                let leadSpan: CGFloat = (activeLeadStyle == .dot) ? (10 + 6.5 + 6.5) : (9 + 13 + 7)
                let spinSpan: CGFloat = isRecognizingTail ? (6 + 10.5) : 0
                let w = min(252, max(88, leadSpan + textW + spinSpan + 10))
                return NSSize(width: ceil(w), height: height)

            case .morphingOrb:
                let textW = transcriptView.preferredWidth(minWidth: 36, maxWidth: 214)
                let spinSpan: CGFloat = isRecognizingTail ? (7 + 11 + 11) : 13
                let w = min(266, max(94, 4 + 24 + 9 + textW + spinSpan))
                return NSSize(width: ceil(w), height: height)
            }
        }

        switch activeStyle {
        case .splitPro:
            return NSSize(width: 56, height: height)
        case .monolithBar:
            return NSSize(width: activeLeadStyle == .dot ? 68 : 74, height: height)
        case .morphingOrb:
            return NSSize(width: 36, height: height)
        }
    }

    override func layout() {
        super.layout()
        guard !isStandbyIdleBar else { return }

        let midY = bounds.height * 0.5

        if !errorLabel.isHidden {
            var x: CGFloat
            switch activeStyle {
            case .splitPro:
                x = 11
            case .monolithBar:
                inlineLeadView.frame = NSRect(x: 10, y: (bounds.height - 14) * 0.5, width: 14, height: 14)
                x = 10 + 14 + 6
            case .morphingOrb:
                inlineLeadView.frame = NSRect(x: 4, y: (bounds.height - 24) * 0.5, width: 24, height: 24)
                x = 4 + 24 + 8
            }
            let s = errorLabel.fittingSize
            let errW = min(172, ceil(s.width))
            errorLabel.frame = NSRect(x: x, y: midY - s.height * 0.5, width: errW, height: ceil(s.height))
            x += errW + 7
            let fixSize = fixControl.preferredSize(height: 20)
            let fixW = ceil(fixSize.width)
            fixControl.frame = NSRect(x: x, y: (bounds.height - 20) * 0.5, width: fixW, height: 20)
            x += fixW + 4
            cancelControl.frame = NSRect(x: x, y: (bounds.height - 18) * 0.5, width: 18, height: 18)
            return
        }

        if !waitLabel.isHidden {
            var x: CGFloat = 10
            waitSpinner.frame = NSRect(x: x, y: (bounds.height - 10.5) * 0.5, width: 10.5, height: 10.5)
            x += 10.5 + 6
            let s = waitLabel.fittingSize
            let waitW = min(ceil(s.width), max(10, bounds.width - x - 10))
            waitLabel.frame = NSRect(x: x, y: midY - s.height * 0.5, width: waitW, height: ceil(s.height))
            layoutHoverCancelIfVisible()
            return
        }

        if !transcriptView.isHidden {
            let textX: CGFloat
            let rightPad: CGFloat
            let textH: CGFloat = (activeStyle == .morphingOrb) ? 18 : 17

            switch activeStyle {
            case .splitPro:
                textX = 12
                rightPad = isRecognizingTail ? 29 : (showTailWave ? 31 : 12)
            case .monolithBar:
                if activeLeadStyle == .dot {
                    breathingDotView.frame = NSRect(x: 10, y: (bounds.height - 6.5) * 0.5, width: 6.5, height: 6.5)
                    textX = 23
                } else {
                    inlineLeadView.frame = NSRect(x: 9, y: (bounds.height - 13) * 0.5, width: 13, height: 13)
                    textX = 29
                }
                rightPad = isRecognizingTail ? 26.5 : 10
            case .morphingOrb:
                inlineLeadView.frame = NSRect(x: 4, y: (bounds.height - 24) * 0.5, width: 24, height: 24)
                textX = 37
                rightPad = isRecognizingTail ? 29 : 13
            }

            let desiredW = transcriptView.preferredWidth(
                minWidth: activeStyle == .monolithBar ? 42 : 34,
                maxWidth: activeStyle == .splitPro ? 212 : 214
            )
            let availableW = max(12, bounds.width - textX - rightPad)
            let finalTextW = min(desiredW, availableW)
            transcriptView.frame = NSRect(x: textX, y: (bounds.height - textH) * 0.5, width: finalTextW, height: textH)

            if isRecognizingTail {
                let spinSide: CGFloat = (activeStyle == .monolithBar) ? 10.5 : 11.0
                let spinGap: CGFloat = (activeStyle == .monolithBar) ? 6.0 : 7.0
                let spinX = min(bounds.width - spinSide - 10, textX + finalTextW + spinGap)
                waitSpinner.frame = NSRect(x: spinX, y: (bounds.height - spinSide) * 0.5, width: spinSide, height: spinSide)
            } else if showTailWave {
                let tbSize = tailBarsView.preferredSize(height: 10)
                let tbX = min(bounds.width - tbSize.width - 11, textX + finalTextW + 7)
                tailBarsView.frame = NSRect(x: tbX, y: (bounds.height - tbSize.height) * 0.5, width: tbSize.width, height: tbSize.height)
            }

            layoutHoverCancelIfVisible()
            return
        }

        // Listening wave layout
        switch activeStyle {
        case .splitPro:
            if !discreteWaveView.isHidden {
                let barsSize = discreteWaveView.preferredSize(height: 14)
                discreteWaveView.frame = NSRect(
                    x: (bounds.width - barsSize.width) * 0.5,
                    y: (bounds.height - barsSize.height) * 0.5,
                    width: barsSize.width,
                    height: barsSize.height
                )
            } else if !waveView.isHidden {
                waveView.frame = NSRect(
                    x: (bounds.width - 34) * 0.5,
                    y: (bounds.height - 14) * 0.5,
                    width: 34,
                    height: 14
                )
            }
        case .monolithBar:
            if activeLeadStyle == .dot {
                breathingDotView.frame = NSRect(x: 10, y: (bounds.height - 6.5) * 0.5, width: 6.5, height: 6.5)
                let barsSize = discreteWaveView.preferredSize(height: 14)
                discreteWaveView.frame = NSRect(
                    x: 23,
                    y: (bounds.height - barsSize.height) * 0.5,
                    width: min(barsSize.width, max(12, bounds.width - 32)),
                    height: barsSize.height
                )
            } else {
                inlineLeadView.frame = NSRect(x: 9, y: (bounds.height - 13) * 0.5, width: 13, height: 13)
                let barsSize = discreteWaveView.preferredSize(height: 14)
                discreteWaveView.frame = NSRect(
                    x: 29,
                    y: (bounds.height - barsSize.height) * 0.5,
                    width: min(barsSize.width, max(12, bounds.width - 38)),
                    height: barsSize.height
                )
            }
        case .morphingOrb:
            break
        }

        layoutHoverCancelIfVisible()
    }

    private func layoutHoverCancelIfVisible() {
        guard !cancelControl.isHidden else { return }
        let x = max(4, bounds.width - 22)
        cancelControl.frame = NSRect(x: x, y: (bounds.height - 18) * 0.5, width: 18, height: 18)
    }
}

// MARK: - Unified Split / Monolith / Morphing Root Container

private final class VoiceSplitHUDRootNSView: NSView {
    let leadingBadge = VoiceHubLeadingBadgeNSView(frame: NSRect(x: 0, y: 0, width: 38, height: 38))
    let haloOrbView = VoiceAcousticHaloNSView(frame: NSRect(x: 0, y: 0, width: 72, height: 72))
    let pillContent = VoicePillContentNSView(frame: NSRect(x: 0, y: 0, width: 56, height: 28))
    let pillSurface: VoiceCapsuleSurfaceNSView

    private var isVisibleHUD = false
    private(set) var targetPillSize = NSSize(width: 56, height: 28)
    private(set) var animatedPillWidth: CGFloat = 56
    private var lastRenderStyle: VoiceHubCapsuleStyle = .splitPro
    private var wasShowingHaloOrb = false

    override var isOpaque: Bool { false }

    init() {
        self.pillSurface = VoiceCapsuleSurfaceNSView(contentView: pillContent, isPill: true, cornerRadius: 14)
        super.init(frame: NSRect(x: 0, y: 0, width: 97.5, height: 38))

        wantsLayer = true
        layer?.masksToBounds = false
        layer?.backgroundColor = NSColor.clear.cgColor

        leadingBadge.autoresizingMask = []
        haloOrbView.autoresizingMask = []
        pillSurface.autoresizingMask = []
        addSubview(leadingBadge)
        addSubview(haloOrbView)
        addSubview(pillSurface)
        haloOrbView.isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setHUDVisible(_ visible: Bool, config: VoiceHUDRenderConfig, standbyIdleBar: Bool, palette: VoiceCapsulePalette) {
        isVisibleHUD = visible
        if !visible {
            leadingBadge.setAnimating(false)
            haloOrbView.setAnimating(false)
            pillContent.setAnimating(false, manager: VoiceInputManager.shared)
        }
        _ = applyStateAndComputeSize(
            from: VoiceInputManager.shared,
            config: config,
            standbyIdleBar: standbyIdleBar,
            palette: palette,
            animated: false
        )
    }

    func setVerificationTimeOverride(_ time: TimeInterval?) {
        leadingBadge.debugTimeOverride = time
        haloOrbView.debugTimeOverride = time
        pillContent.setVerificationTimeOverride(time)
    }

    func updateAudioLevel(_ raw: Float) {
        pillContent.updateAudioLevel(raw)
        leadingBadge.smoothedLevel = pillContent.waveView.smoothedLevel
        haloOrbView.smoothedLevel = pillContent.waveView.smoothedLevel
    }

    var needsWidthAnimation: Bool {
        abs(targetPillSize.width - animatedPillWidth) > 0.6
    }

    @discardableResult
    func stepWidthAnimation(config: VoiceHUDRenderConfig, standbyIdleBar: Bool, palette: VoiceCapsulePalette) -> NSSize {
        let diff = targetPillSize.width - animatedPillWidth
        if abs(diff) <= 0.6 {
            animatedPillWidth = targetPillSize.width
        } else {
            animatedPillWidth += diff * 0.28
        }
        return layoutForCurrentWidth(
            config: config,
            standbyIdleBar: standbyIdleBar,
            isError: VoiceInputManager.shared.isErrorState,
            showSoloHaloOrb: isShowingHaloOrb(manager: VoiceInputManager.shared, config: config),
            palette: palette
        )
    }

    private func isShowingHaloOrb(manager: VoiceInputManager, config: VoiceHUDRenderConfig) -> Bool {
        config.style == .morphingOrb && !manager.isErrorState && manager.liveText.isEmpty
    }

    @discardableResult
    func applyStateAndComputeSize(
        from manager: VoiceInputManager,
        config: VoiceHUDRenderConfig,
        standbyIdleBar: Bool,
        palette: VoiceCapsulePalette,
        animated: Bool = true
    ) -> NSSize {
        let showError = manager.isErrorState
        let showWarmup = !showError && manager.isRecording && !manager.isMicReady
        let showActiveWave = !showError && !showWarmup
        let soloHaloOrb = !standbyIdleBar && isShowingHaloOrb(manager: manager, config: config)
        let styleSwitched = (lastRenderStyle != config.style)
        lastRenderStyle = config.style

        // Reset animated width smoothly when transitioning out of solo 36pt orb in style 04
        if wasShowingHaloOrb && !soloHaloOrb {
            animatedPillWidth = 36
        }
        wasShowingHaloOrb = soloHaloOrb

        switch config.style {
        case .splitPro:
            haloOrbView.isHidden = true
            let hideBadge = (!showError && config.badgeStyle == .hidden)
            leadingBadge.isHidden = hideBadge
            pillSurface.isHidden = false
            if !hideBadge {
                leadingBadge.update(
                    hubIcon: config.hubIcon,
                    style: config.badgeStyle,
                    animation: config.iconAnimation,
                    isError: showError,
                    palette: palette
                )
                leadingBadge.smoothedLevel = max(0.10, CGFloat(manager.audioLevel))
            }

        case .monolithBar:
            leadingBadge.isHidden = true
            haloOrbView.isHidden = true
            pillSurface.isHidden = false

        case .morphingOrb:
            leadingBadge.isHidden = true
            haloOrbView.isHidden = !soloHaloOrb
            pillSurface.isHidden = soloHaloOrb
            if soloHaloOrb {
                haloOrbView.update(
                    hubIcon: config.hubIcon,
                    ringStyle: config.orbRingStyle,
                    showProgressSpinner: showWarmup || manager.isRecognizing,
                    palette: palette
                )
                haloOrbView.smoothedLevel = max(0.10, CGFloat(manager.audioLevel))
            }
        }

        pillContent.refresh(from: manager, config: config, standbyIdleBar: standbyIdleBar, palette: palette)
        let desiredPillSize = pillContent.preferredSize()
        targetPillSize = desiredPillSize

        if !animated || styleSwitched || abs(animatedPillWidth - desiredPillSize.width) < 1.0 {
            animatedPillWidth = desiredPillSize.width
        }

        let isActiveSession = isVisibleHUD && !standbyIdleBar && (showActiveWave || manager.isPreviewDemo)
            && (manager.isRecording || manager.isRecognizing || manager.isPreviewDemo)

        leadingBadge.setAnimating(isActiveSession && !leadingBadge.isHidden)
        haloOrbView.setAnimating(isVisibleHUD && !haloOrbView.isHidden && (manager.isRecording || manager.isRecognizing || manager.isPreviewDemo))
        pillContent.setAnimating(isVisibleHUD, manager: manager)

        return layoutForCurrentWidth(
            config: config,
            standbyIdleBar: standbyIdleBar,
            isError: showError,
            showSoloHaloOrb: soloHaloOrb,
            palette: palette
        )
    }

    private func layoutForCurrentWidth(
        config: VoiceHUDRenderConfig,
        standbyIdleBar: Bool,
        isError: Bool,
        showSoloHaloOrb: Bool,
        palette: VoiceCapsulePalette
    ) -> NSSize {
        let widthToUse = round(animatedPillWidth * 2.0) * 0.5
        let pillHeight = targetPillSize.height
        let alpha: CGFloat = standbyIdleBar ? 0.58 : 1.0
        pillSurface.apply(palette: palette, cornerRadius: round(pillHeight * 0.5 * 2.0) * 0.5, alpha: alpha)

        let totalSize: NSSize
        switch config.style {
        case .splitPro:
            let hideBadge = leadingBadge.isHidden
            if !hideBadge {
                leadingBadge.frame = NSRect(x: 0, y: 0, width: 38, height: 38)
                // Core 28x28 orb occupies x: 5...33 inside 38x38 leadingBadge -> exact 4.5pt split gap.
                pillSurface.frame = NSRect(x: 37.5, y: 5, width: widthToUse, height: pillHeight)
                totalSize = NSSize(width: ceil(37.5 + widthToUse + 4.0), height: 38)
            } else {
                pillSurface.frame = NSRect(x: 4, y: 5, width: widthToUse, height: pillHeight)
                totalSize = NSSize(width: ceil(widthToUse + 8.0), height: 38)
            }

        case .monolithBar:
            if standbyIdleBar {
                pillSurface.frame = NSRect(x: 4, y: 4, width: widthToUse, height: pillHeight)
                totalSize = NSSize(width: ceil(widthToUse + 8.0), height: 13)
            } else {
                let canvasH: CGFloat = 34
                let y = (canvasH - pillHeight) * 0.5
                pillSurface.frame = NSRect(x: 4, y: y, width: widthToUse, height: pillHeight)
                totalSize = NSSize(width: ceil(widthToUse + 8.0), height: canvasH)
            }

        case .morphingOrb:
            let canvasH: CGFloat = 72
            if showSoloHaloOrb && !isError {
                haloOrbView.frame = NSRect(x: 4, y: 0, width: 72, height: 72)
                totalSize = NSSize(width: 80, height: canvasH)
            } else {
                let y = (canvasH - pillHeight) * 0.5
                pillSurface.frame = NSRect(x: 4, y: y, width: widthToUse, height: pillHeight)
                totalSize = NSSize(width: ceil(widthToUse + 8.0), height: canvasH)
            }
        }

        frame.size = totalSize
        pillSurface.layoutSubtreeIfNeeded()
        return totalSize
    }
}

// MARK: - VoiceHUDController

final class VoiceHUDController {
    static let shared = VoiceHUDController()

    private let tier1Panel: VoiceHUDPanel
    private let rootView: VoiceSplitHUDRootNSView

    private var hideWorkItem: DispatchWorkItem?
    private var widthAnimTimer: Timer?
    private var cancellables: Set<AnyCancellable> = []
    private var lastLayoutSize: NSSize = .zero

    private init() {
        let p1 = VoiceHUDPanel(
            contentRect: NSRect(x: 0, y: 0, width: 98, height: 38),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p1.allowKeyFocus = false
        p1.becomesKeyOnlyIfNeeded = true
        p1.isFloatingPanel = true
        p1.level = .statusBar
        p1.backgroundColor = .clear
        p1.isOpaque = false
        p1.hasShadow = true
        p1.ignoresMouseEvents = false
        p1.animationBehavior = .none
        p1.hidesOnDeactivate = false
        p1.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]

        let root = VoiceSplitHUDRootNSView()
        p1.contentView = root

        self.tier1Panel = p1
        self.rootView = root
        bindManager()
        syncStandbyIdleBarIfNeeded()
    }

    deinit {
        widthAnimTimer?.invalidate()
    }

    private func shouldShowStandbyIdleBar() -> Bool {
        let mgr = VoiceInputManager.shared
        let settings = InputSettings.shared
        return !mgr.isRecording
            && !mgr.isRecognizing
            && !mgr.isErrorState
            && !mgr.isPreviewDemo
            && mgr.liveText.isEmpty
            && settings.voiceHubCapsuleStyle == .monolithBar
            && settings.voiceMonolithIdleBar
    }

    private func syncStandbyIdleBarIfNeeded() {
        guard shouldShowStandbyIdleBar() else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.shouldShowStandbyIdleBar() else { return }
            self.show()
        }
    }

    private func bindManager() {
        let mgr = VoiceInputManager.shared
        mgr.$audioLevel
            .receive(on: DispatchQueue.main)
            .sink { [weak self] level in
                self?.rootView.updateAudioLevel(level)
            }
            .store(in: &cancellables)

        let settings = InputSettings.shared
        let publishers: [AnyPublisher<Void, Never>] = [
            mgr.$isRecording.map { _ in () }.eraseToAnyPublisher(),
            mgr.$isMicReady.map { _ in () }.eraseToAnyPublisher(),
            mgr.$isRecognizing.map { _ in () }.eraseToAnyPublisher(),
            mgr.$isErrorState.map { _ in () }.eraseToAnyPublisher(),
            mgr.$liveText.map { _ in () }.eraseToAnyPublisher(),
            mgr.$isPreviewDemo.map { _ in () }.eraseToAnyPublisher(),
            mgr.$statusText.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubCapsuleStyle.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubWaveStyle.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubTailWave.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceMonolithLeadStyle.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceMonolithIdleBar.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceOrbRingStyle.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubIcon.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubBadgeStyle.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubCapsuleTone.map { _ in () }.eraseToAnyPublisher(),
            settings.$voiceHubIconAnimation.map { _ in () }.eraseToAnyPublisher()
        ]

        Publishers.MergeMany(publishers)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                self?.handleSettingsOrStateChange()
            }
            .store(in: &cancellables)
    }

    private func handleSettingsOrStateChange() {
        let mgr = VoiceInputManager.shared
        let isSessionActive = mgr.isRecording || mgr.isRecognizing || mgr.isErrorState || mgr.isPreviewDemo || !mgr.liveText.isEmpty
        if isSessionActive || shouldShowStandbyIdleBar() {
            if !tier1Panel.isVisible {
                show()
            } else {
                updateLayout(animated: true)
            }
        } else if tier1Panel.isVisible {
            performHide()
        }
    }

    func refreshAppearanceAndLayout() {
        DispatchQueue.main.async { [weak self] in
            self?.handleSettingsOrStateChange()
        }
    }

    func show() {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        lastLayoutSize = .zero
        let config = VoiceHUDRenderConfig.fromSettings()
        let standby = shouldShowStandbyIdleBar()
        let palette = currentPalette(for: config.tone)
        rootView.setHUDVisible(true, config: config, standbyIdleBar: standby, palette: palette)
        updateLayout(animated: false)
        tier1Panel.orderFrontRegardless()
    }

    func updateLayout(animated: Bool = true) {
        let manager = VoiceInputManager.shared
        let config = VoiceHUDRenderConfig.fromSettings()
        let standby = shouldShowStandbyIdleBar()
        let totalSize = applyStateAndComputeSize(
            manager: manager,
            config: config,
            standbyIdleBar: standby,
            animated: animated
        )
        applyPanelGeometry(totalSize: totalSize, style: config.style, standbyIdleBar: standby)

        if animated && rootView.needsWidthAnimation {
            startWidthAnimationTimer()
        } else {
            stopWidthAnimationTimer()
        }
    }

    private func applyPanelGeometry(totalSize: NSSize, style: VoiceHubCapsuleStyle, standbyIdleBar: Bool) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let backingScale = max(1.0, screen?.backingScaleFactor ?? 2.0)
        let bottomGapPt: CGFloat = max(10.0, 16.0 / backingScale)

        let yOffset: CGFloat
        switch style {
        case .morphingOrb where !standbyIdleBar:
            // Keep 36pt solo orb & 32pt expanded pill vertically locked to the same centerline as 06/03.
            yOffset = visibleFrame.minY + bottomGapPt - 13.0
        default:
            yOffset = visibleFrame.minY + bottomGapPt
        }

        let frame1 = NSRect(
            x: round(visibleFrame.midX - totalSize.width * 0.5),
            y: round(yOffset),
            width: totalSize.width,
            height: totalSize.height
        )
        let sizeChanged = abs(lastLayoutSize.width - totalSize.width) > 0.5
            || abs(lastLayoutSize.height - totalSize.height) > 0.5
        tier1Panel.setFrame(frame1, display: true)
        rootView.frame = NSRect(origin: .zero, size: totalSize)
        rootView.layoutSubtreeIfNeeded()
        if sizeChanged {
            lastLayoutSize = totalSize
            tier1Panel.invalidateShadow()
        }
    }

    private func startWidthAnimationTimer() {
        guard widthAnimTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            guard let self, self.tier1Panel.isVisible else {
                self?.stopWidthAnimationTimer()
                return
            }
            let config = VoiceHUDRenderConfig.fromSettings()
            let standby = self.shouldShowStandbyIdleBar()
            self.applyToneAppearance(config.tone)
            let palette = self.currentPalette(for: config.tone)
            let totalSize = self.rootView.stepWidthAnimation(config: config, standbyIdleBar: standby, palette: palette)
            self.applyPanelGeometry(totalSize: totalSize, style: config.style, standbyIdleBar: standby)
            if !self.rootView.needsWidthAnimation {
                self.stopWidthAnimationTimer()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        widthAnimTimer = timer
    }

    private func stopWidthAnimationTimer() {
        widthAnimTimer?.invalidate()
        widthAnimTimer = nil
    }

    @discardableResult
    private func applyStateAndComputeSize(
        manager: VoiceInputManager,
        config: VoiceHUDRenderConfig,
        standbyIdleBar: Bool,
        animated: Bool = false
    ) -> NSSize {
        applyToneAppearance(config.tone)
        let palette = currentPalette(for: config.tone)
        return rootView.applyStateAndComputeSize(
            from: manager,
            config: config,
            standbyIdleBar: standbyIdleBar,
            palette: palette,
            animated: animated
        )
    }

    func hide(after delay: TimeInterval = 0) {
        hideWorkItem?.cancel()
        if delay <= 0 {
            performHide()
            return
        }
        let work = DispatchWorkItem { [weak self] in
            self?.performHide()
        }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func performHide() {
        stopWidthAnimationTimer()
        if shouldShowStandbyIdleBar() {
            show()
            return
        }
        lastLayoutSize = .zero
        let config = VoiceHUDRenderConfig.fromSettings()
        let palette = currentPalette(for: config.tone)
        rootView.setHUDVisible(false, config: config, standbyIdleBar: false, palette: palette)
        tier1Panel.orderOut(nil)
    }

    private func applyToneAppearance(_ tone: VoiceHubCapsuleTone) {
        let target: NSAppearance?
        switch tone {
        case .dark:
            target = NSAppearance(named: .darkAqua)
        case .light:
            target = NSAppearance(named: .aqua)
        case .auto:
            target = nil
        }
        if tier1Panel.appearance !== target {
            tier1Panel.appearance = target
        }
    }

    private func currentPalette(for tone: VoiceHubCapsuleTone) -> VoiceCapsulePalette {
        let app = tier1Panel.appearance ?? NSApp.effectiveAppearance
        return VoiceCapsulePalette.resolve(for: tone, appearance: app)
    }

    // MARK: - Automated Geometry Assertions & Offscreen PNG Verification

    static func runRenderVerification(outputDir: String) -> Bool {
        _ = NSApplication.shared
        let outURL = URL(fileURLWithPath: outputDir, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: outURL, withIntermediateDirectories: true)
        } catch {
            print("VERIFY_FAIL: cannot create outputDir \(outputDir): \(error)")
            return false
        }

        let ctrl = VoiceHUDController.shared
        let mgr = VoiceInputManager.shared
        ctrl.rootView.setVerificationTimeOverride(1.366)
        defer { ctrl.rootView.setVerificationTimeOverride(nil) }

        struct Scenario {
            let filename: String
            let config: VoiceHUDRenderConfig
            let isRecording: Bool
            let isMicReady: Bool
            let isRecognizing: Bool
            let isErrorState: Bool
            let audioLevel: Float
            let liveText: String
            let statusText: String
            let expectedPillHeight: CGFloat?
        }

        func cfg(
            style: VoiceHubCapsuleStyle,
            icon: HugeIcon = .mic01,
            badgeStyle: VoiceHubBadgeStyle = .solid,
            anim: VoiceHubIconAnimation = .pulse,
            wave: VoiceHubWaveStyle = .bars,
            tailWave: Bool = true,
            lead: VoiceMonolithLeadStyle = .icon,
            idleBar: Bool = false,
            orbRing: VoiceOrbRingStyle = .organic,
            tone: VoiceHubCapsuleTone = .light
        ) -> VoiceHUDRenderConfig {
            VoiceHUDRenderConfig(
                style: style,
                hubIcon: icon,
                badgeStyle: badgeStyle,
                iconAnimation: anim,
                waveStyle: wave,
                tailWaveEnabled: tailWave,
                monolithLeadStyle: lead,
                monolithIdleBarEnabled: idleBar,
                orbRingStyle: orbRing,
                tone: tone
            )
        }

        let scenarios: [Scenario] = [
            Scenario(
                filename: "06_split_dark_outline_orbit.png",
                config: cfg(style: .splitPro, icon: .mic01, badgeStyle: .outline, anim: .orbit, wave: .bars, tone: .dark),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.68, liveText: "", statusText: "", expectedPillHeight: 28
            ),
            Scenario(
                filename: "06_split_light_ripple.png",
                config: cfg(style: .splitPro, icon: .voice, badgeStyle: .solid, anim: .ripple, wave: .bars, tone: .light),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.66, liveText: "", statusText: "", expectedPillHeight: 28
            ),
            Scenario(
                filename: "06_split_light_bounce.png",
                config: cfg(style: .splitPro, icon: .mic01, badgeStyle: .solid, anim: .bounce, wave: .bars, tone: .light),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.72, liveText: "", statusText: "", expectedPillHeight: 28
            ),
            Scenario(
                filename: "06_split_dark_breathe.png",
                config: cfg(style: .splitPro, icon: .mic01, badgeStyle: .solid, anim: .breathe, wave: .crest, tone: .dark),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.64, liveText: "", statusText: "", expectedPillHeight: 28
            ),
            Scenario(
                filename: "06_split_light_text_tailwave.png",
                config: cfg(style: .splitPro, icon: .mic01, badgeStyle: .solid, anim: .pulse, wave: .bars, tailWave: true, tone: .light),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.68, liveText: "下午三点同步新版语音胶囊设计，实时流式出字非常顺滑", statusText: "", expectedPillHeight: 28
            ),
            Scenario(
                filename: "03_monolith_light_icon_bars.png",
                config: cfg(style: .monolithBar, icon: .audioWave01, lead: .icon, tone: .light),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.74, liveText: "", statusText: "", expectedPillHeight: 26
            ),
            Scenario(
                filename: "03_monolith_dark_dot_longtext.png",
                config: cfg(style: .monolithBar, icon: .audioWave01, lead: .dot, tone: .dark),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.60, liveText: "下午三点同步设计方案，把语音胶囊打磨得更克制精致", statusText: "", expectedPillHeight: 26
            ),
            Scenario(
                filename: "04_orb_light_organic_solo.png",
                config: cfg(style: .morphingOrb, icon: .voice, orbRing: .organic, tone: .light),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.76, liveText: "", statusText: "", expectedPillHeight: nil
            ),
            Scenario(
                filename: "04_orb_dark_expanded_text.png",
                config: cfg(style: .morphingOrb, icon: .voice, orbRing: .organic, tone: .dark),
                isRecording: true, isMicReady: true, isRecognizing: false, isErrorState: false,
                audioLevel: 0.65, liveText: "确认发送给研发团队，准备今晚构建", statusText: "", expectedPillHeight: 32
            ),
            Scenario(
                filename: "06_split_light_error.png",
                config: cfg(style: .splitPro, icon: .mic01, badgeStyle: .solid, anim: .pulse, tone: .light),
                isRecording: false, isMicReady: true, isRecognizing: false, isErrorState: true,
                audioLevel: 0, liveText: "", statusText: "语音凭据失效", expectedPillHeight: 28
            )
        ]

        var allPassed = true

        for s in scenarios {
            mgr.applyVerificationState(
                isRecording: s.isRecording,
                isMicReady: s.isMicReady,
                isRecognizing: s.isRecognizing,
                isErrorState: s.isErrorState,
                isHandsFreeLocked: false,
                audioLevel: s.audioLevel,
                liveText: s.liveText,
                statusText: s.statusText,
                elapsedSeconds: 3
            )

            let size1 = ctrl.applyStateAndComputeSize(
                manager: mgr,
                config: s.config,
                standbyIdleBar: false,
                animated: false
            )

            ctrl.rootView.frame = NSRect(origin: .zero, size: size1)
            ctrl.rootView.layoutSubtreeIfNeeded()

            if let expectedH = s.expectedPillHeight {
                if ctrl.rootView.pillSurface.isHidden {
                    print("VERIFY_FAIL [\(s.filename)]: pillSurface unexpectedly hidden")
                    allPassed = false
                }
                if abs(ctrl.rootView.pillSurface.frame.height - expectedH) > 0.5 {
                    print("VERIFY_FAIL [\(s.filename)]: pillSurface height \(ctrl.rootView.pillSurface.frame.height) != \(expectedH)")
                    allPassed = false
                }
                if ctrl.rootView.pillContent.frame != ctrl.rootView.pillSurface.bounds {
                    print("VERIFY_FAIL [\(s.filename)]: pillContent frame \(ctrl.rootView.pillContent.frame) != pillSurface bounds \(ctrl.rootView.pillSurface.bounds)")
                    allPassed = false
                }
                if !assertSubviewsWithinBounds(ctrl.rootView.pillContent, label: s.filename, minYInset: 2) {
                    allPassed = false
                }
            } else {
                if ctrl.rootView.haloOrbView.isHidden || !ctrl.rootView.pillSurface.isHidden {
                    print("VERIFY_FAIL [\(s.filename)]: expected solo haloOrbView visible and pillSurface hidden")
                    allPassed = false
                }
            }

            if !ctrl.rootView.leadingBadge.isHidden {
                let circleRightEdge = ctrl.rootView.leadingBadge.frame.minX + 5 + 28
                let splitGap = ctrl.rootView.pillSurface.frame.minX - circleRightEdge
                if abs(splitGap - 4.5) > 0.5 {
                    print("VERIFY_FAIL [\(s.filename)]: split gap \(splitGap) != 4.5")
                    allPassed = false
                }
            }

            let pad: CGFloat = 18
            let canvasSize = NSSize(width: size1.width + pad * 2, height: size1.height + pad * 2)

            let canvas = NSView(frame: NSRect(origin: .zero, size: canvasSize))
            canvas.wantsLayer = true
            canvas.layer?.backgroundColor = (s.config.tone == .dark)
                ? NSColor(srgbRed: 0.071, green: 0.071, blue: 0.082, alpha: 1.0).cgColor
                : NSColor(srgbRed: 0.949, green: 0.949, blue: 0.957, alpha: 1.0).cgColor
            canvas.appearance = NSAppearance(named: s.config.tone == .dark ? .darkAqua : .aqua)

            ctrl.rootView.removeFromSuperview()
            ctrl.rootView.frame = NSRect(
                x: round((canvasSize.width - size1.width) * 0.5),
                y: pad,
                width: size1.width,
                height: size1.height
            )
            canvas.addSubview(ctrl.rootView)
            canvas.layoutSubtreeIfNeeded()

            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(canvasSize.width * 2),
                pixelsHigh: Int(canvasSize.height * 2),
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            ) else {
                print("VERIFY_FAIL [\(s.filename)]: bitmap creation failed")
                allPassed = false
                continue
            }
            rep.size = canvasSize
            canvas.cacheDisplay(in: canvas.bounds, to: rep)

            guard let pngData = rep.representation(using: .png, properties: [:]) else {
                print("VERIFY_FAIL [\(s.filename)]: PNG encoding failed")
                allPassed = false
                continue
            }
            let fileURL = outURL.appendingPathComponent(s.filename)
            do {
                try pngData.write(to: fileURL)
                print("VERIFY_PASS [\(s.filename)] size=\(Int(size1.width))x\(Int(size1.height))")
            } catch {
                print("VERIFY_FAIL [\(s.filename)]: write error \(error)")
                allPassed = false
            }

            ctrl.rootView.removeFromSuperview()
            ctrl.tier1Panel.contentView = ctrl.rootView
        }

        mgr.cancelSession(silent: true)
        return allPassed
    }

    private static func assertSubviewsWithinBounds(_ container: NSView, label: String, minYInset: CGFloat) -> Bool {
        var ok = true
        let b = container.bounds
        for sub in container.subviews where !sub.isHidden {
            let f = sub.frame
            if f.minX < -0.5 || f.maxX > b.width + 0.5 || f.minY < minYInset - 0.5 || f.maxY > b.height - minYInset + 0.5 {
                print("VERIFY_FAIL [\(label)]: subview \(type(of: sub)) frame \(f) out of bounds \(b) (minYInset=\(minYInset))")
                ok = false
            }
            for inner in sub.subviews where !inner.isHidden {
                let ib = sub.bounds
                let inf = inner.frame
                if inf.minX < -0.5 || inf.maxX > ib.width + 0.5 || inf.minY < -0.5 || inf.maxY > ib.height + 0.5 {
                    print("VERIFY_FAIL [\(label)]: inner \(type(of: inner)) frame \(inf) out of parent \(type(of: sub)) bounds \(ib)")
                    ok = false
                }
            }
        }
        return ok
    }
}
