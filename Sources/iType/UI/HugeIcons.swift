import Cocoa
import SwiftUI

/// Official Hugeicons (24x24, 1.5px stroke) vector icon set shared by iType and iTypeSettings.
enum HugeIcon: String, CaseIterable, Codable, Identifiable, Hashable {
    case mic01 = "mic-01"
    case mic02 = "mic-02"
    case micOff01 = "mic-off-01"
    case voice = "voice"
    case audioWave01 = "audio-wave-01"
    case radio = "radio"
    case quillWrite01 = "quill-write-01"
    case command = "command"
    case keyboard = "keyboard"
    case computerTerminal01 = "computer-terminal-01"
    case monogramP = "monogram-p"
    case clipboard = "clipboard"
    case slidersHorizontal = "sliders-horizontal"
    case search01 = "search-01"
    case sun03 = "sun-03"
    case moon02 = "moon-02"
    case layout2Column = "layout-2-column"
    case layoutTop = "layout-top"
    case cloud = "cloud"
    case cpu = "cpu"
    case server = "server"
    case flash = "flash"
    case book02 = "book-02"
    case refresh = "refresh"
    case checkmarkCircle02 = "checkmark-circle-02"
    case tick02 = "tick-02"
    case cancel01 = "cancel-01"
    case plusSign = "plus-sign"
    case minusSign = "minus-sign"
    case delete02 = "delete-02"
    case settings02 = "settings-02"
    case lock = "lock"
    case unlock = "unlock"
    case volumeHigh = "volume-high"
    case volumeOff = "volume-off"
    case textCheck = "text-check"
    case clean = "clean"
    case briefcase01 = "briefcase-01"
    case translate = "translate"
    case listView = "list-view"
    case cornerDownLeft = "corner-down-left"
    case sent = "sent"
    case bubbleChat = "bubble-chat"
    case copy01 = "copy-01"
    case alertCircle = "alert-circle"
    case arrowRight01 = "arrow-right-01"
    case arrowLeft01 = "arrow-left-01"
    case arrowDown01 = "arrow-down-01"
    case arrowUp01 = "arrow-up-01"
    case infoCircle = "info-circle"
    case shieldCheck = "shield-check"
    case key01 = "key-01"
    case globe = "globe"
    case pencilEdit02 = "pencil-edit-02"
    case edit02 = "edit-02"
    case view = "view"
    case viewOff = "view-off"
    case folder01 = "folder-01"
    case download01 = "download-01"
    case upload01 = "upload-01"
    case squareArrowUpRight = "square-arrow-up-right"
    case wrench01 = "wrench-01"

    var id: String { rawValue }
}

enum HugeIcons {
    private struct RawSVGKey: Hashable {
        let icon: HugeIcon
        let strokeTier: Int
    }

    private struct SizedIconKey: Hashable {
        let icon: HugeIcon
        let pixelSize: Int
        let strokeTier: Int
    }

    private struct TintedIconKey: Hashable {
        let icon: HugeIcon
        let halfPt: Int
        let r: UInt8
        let g: UInt8
        let b: UInt8
        let a: UInt8
    }

    private static let lock = NSLock()
    private static var rawSVGCache: [RawSVGKey: NSImage] = [:]
    private static var sizedTemplateCache: [SizedIconKey: NSImage] = [:]
    private static var tintedCache: [TintedIconKey: NSImage] = [:]

    private static func quantizedPointSize(_ size: CGFloat) -> CGFloat {
        max(8.0, (size * 2.0).rounded() * 0.5)
    }

    private static func strokeTier(forPointSize pt: CGFloat) -> Int {
        if pt <= 10.5 {
            return 180
        } else if pt <= 14.5 {
            return 165
        } else {
            return 150
        }
    }

    private static func strokeWidthString(forTier tier: Int) -> String {
        switch tier {
        case 180: return "1.8"
        case 165: return "1.65"
        default: return "1.5"
        }
    }

    private static func rawSVGImage(_ icon: HugeIcon, strokeTier: Int) -> NSImage {
        let key = RawSVGKey(icon: icon, strokeTier: strokeTier)
        lock.lock()
        if let cached = rawSVGCache[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let strokeAttr = "stroke-width=\"\(strokeWidthString(forTier: strokeTier))\""
        let body = svgBody(for: icon)
            .replacingOccurrences(of: "currentColor", with: "#000000")
            .replacingOccurrences(of: "stroke-width=\"1.5\"", with: strokeAttr)
        let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 24 24\" width=\"24\" height=\"24\">\(body)</svg>"
        let image = NSImage(data: Data(svg.utf8)) ?? NSImage(size: NSSize(width: 24, height: 24))

        lock.lock()
        rawSVGCache[key] = image
        lock.unlock()
        return image
    }

    private static func rasterizeSVG(_ icon: HugeIcon, size: CGFloat, tintColor: NSColor?) -> NSImage {
        let pt = quantizedPointSize(size)
        let tier = strokeTier(forPointSize: pt)
        // @3x supersampling (1.5x of @2x Retina) stays within Nyquist < 2x downscale limit while keeping curves sharp.
        let px = max(24, Int(ceil(pt * 3.0)))
        let raw = rawSVGImage(icon, strokeTier: tier)
        let imgSize = NSSize(width: pt, height: pt)
        let drawRect = NSRect(origin: .zero, size: imgSize)

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: px,
            pixelsHigh: px,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            let fallback = NSImage(size: imgSize, flipped: false) { rect in
                if let current = NSGraphicsContext.current {
                    current.imageInterpolation = .high
                    current.cgContext.setAllowsAntialiasing(true)
                    current.cgContext.setShouldAntialias(true)
                    current.cgContext.interpolationQuality = .high
                }
                raw.draw(in: rect)
                if let tintColor {
                    tintColor.setFill()
                    rect.fill(using: .sourceAtop)
                }
                return true
            }
            fallback.isTemplate = (tintColor == nil)
            return fallback
        }

        rep.size = imgSize
        NSGraphicsContext.saveGraphicsState()
        if let gctx = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = gctx
            gctx.imageInterpolation = .high
            gctx.cgContext.setAllowsAntialiasing(true)
            gctx.cgContext.setShouldAntialias(true)
            gctx.cgContext.interpolationQuality = .high
        }
        raw.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
        if let tintColor {
            tintColor.setFill()
            drawRect.fill(using: .sourceAtop)
        }
        NSGraphicsContext.restoreGraphicsState()

        let img = NSImage(size: imgSize)
        img.addRepresentation(rep)
        img.isTemplate = (tintColor == nil)
        return img
    }

    static func templateImage(_ icon: HugeIcon, size: CGFloat = 24) -> NSImage {
        let pt = quantizedPointSize(size)
        let tier = strokeTier(forPointSize: pt)
        let px = max(24, Int(ceil(pt * 3.0)))
        let key = SizedIconKey(icon: icon, pixelSize: px, strokeTier: tier)

        lock.lock()
        if let cached = sizedTemplateCache[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let rendered = rasterizeSVG(icon, size: pt, tintColor: nil)

        lock.lock()
        sizedTemplateCache[key] = rendered
        lock.unlock()
        return rendered
    }

    static func tintedImage(_ icon: HugeIcon, size: CGFloat, color: NSColor) -> NSImage {
        let pt = quantizedPointSize(size)
        let halfPt = Int((pt * 2.0).rounded())
        let srgb = color.usingColorSpace(.sRGB) ?? color
        let toByte: (CGFloat) -> UInt8 = { c in
            UInt8(max(0, min(255, Int((c * 255.0).rounded()))))
        }
        let key = TintedIconKey(
            icon: icon,
            halfPt: halfPt,
            r: toByte(srgb.redComponent),
            g: toByte(srgb.greenComponent),
            b: toByte(srgb.blueComponent),
            a: toByte(srgb.alphaComponent)
        )

        lock.lock()
        if let cached = tintedCache[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let rendered = rasterizeSVG(icon, size: pt, tintColor: color)

        lock.lock()
        if tintedCache.count >= 256 {
            tintedCache.removeAll(keepingCapacity: true)
        }
        tintedCache[key] = rendered
        lock.unlock()
        return rendered
    }

    private static func svgBody(for icon: HugeIcon) -> String {
        switch icon {
        case .mic01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M7 6.5a4.5 4.5 0 0 1 9 0v5a4.5 4.5 0 1 1-9 0zM11.5 19h-.417A7.18 7.18 0 0 1 4 13m7.5 6h.417A7.18 7.18 0 0 0 19 13m-7.5 6v3\"/>"
        case .mic02:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M12 18v4m0-4h-.48A6.543 6.543 0 0 1 5 12m7 6h.48A6.543 6.543 0 0 0 19 12m-7 10h3m-3 0H9M8 6a4 4 0 1 1 8 0v5a4 4 0 0 1-8 0z\"/>"
        case .micOff01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M8.157 4.157A4.5 4.5 0 0 1 16.5 6.5v5q-.001.467-.092.908M7.5 7.5v4a4.5 4.5 0 0 0 7.422 3.422M2 2l20 20m-10-3h-.417A7.18 7.18 0 0 1 4.5 13m7.5 6h.417a7.17 7.17 0 0 0 4.77-1.813M12 19v3m7.5-9a7.2 7.2 0 0 1-.597 1.903\"/>"
        case .voice:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M2.5 12c0-4.478 0-6.718 1.391-8.109S7.521 2.5 12 2.5c4.478 0 6.718 0 8.109 1.391S21.5 7.521 21.5 12c0 4.478 0 6.718-1.391 8.109S16.479 21.5 12 21.5c-4.478 0-6.718 0-8.109-1.391S2.5 16.479 2.5 12Z\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M12 8v8m-3-6v4m-3-3v2m9-3v4m3-3v2\"/></g>"
        case .audioWave01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M9 3v18M6 7v10m6-11v12m3-9v6m3-8v10m3-6v2M3 11v2\"/>"
        case .radio:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><circle cx=\"14.5\" cy=\"13.5\" r=\"3.5\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M2 13.5c0-3.759 0-5.638 1.053-6.893a4.5 4.5 0 0 1 .554-.554C4.862 5 6.741 5 10.5 5h3c3.759 0 5.638 0 6.892 1.053q.302.253.555.554C22 7.862 22 9.741 22 13.5s0 5.638-1.053 6.892a4.5 4.5 0 0 1-.555.555C19.138 22 17.26 22 13.5 22h-3c-3.759 0-5.638 0-6.893-1.053a4.5 4.5 0 0 1-.554-.555C2 19.138 2 17.26 2 13.5\"/><path stroke-linecap=\"round\" d=\"m10 5l4-3M6 12h1m-1 3h1\"/></g>"
        case .quillWrite01:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M5.076 17C4.089 4.545 12.912 1.012 19.973 2.224c.286 4.128-1.734 5.673-5.58 6.387c.742.776 2.055 1.753 1.913 2.974c-.1.868-.69 1.295-1.87 2.147C11.85 15.6 8.854 16.78 5.076 17\"/><path d=\"M4 22c0-6.5 3.848-9.818 6.5-12\"/></g>"
        case .command:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M15 9v6H9V9zm0 6h3a3 3 0 1 1-3 3zm-6 .002H6a3 3 0 1 0 3 3zM15 9V6a3 3 0 1 1 3 3zM9 9V6a3 3 0 1 0-3 3z\"/>"
        case .keyboard:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-width=\"1.5\"><path d=\"M14.5 7h-5c-3.287 0-4.931 0-6.038.908a4 4 0 0 0-.554.554C2 9.57 2 11.212 2 14.5s0 4.931.908 6.038a4 4 0 0 0 .554.554C4.57 22 6.212 22 9.5 22h5c3.288 0 4.931 0 6.038-.908q.304-.25.554-.554C22 19.43 22 17.788 22 14.5c0-3.287 0-4.931-.908-6.038a4 4 0 0 0-.554-.554C19.43 7 17.788 7 14.5 7Z\"/><path stroke-linejoin=\"round\" d=\"M12 7V5a1 1 0 0 1 1-1a1 1 0 0 0 1-1V2M7 12h1m3.5 0h1m3.5 0h1M7 17h10\"/></g>"
        case .computerTerminal01:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"m7.5 7.5l1.227 1.057c.515.445.773.667.773.943s-.258.498-.773.943L7.5 11.5m4 1h4\"/><path d=\"M12 21c3.75 0 5.625 0 6.939-.955a5 5 0 0 0 1.106-1.106C21 17.625 21 15.749 21 12s0-5.625-.955-6.939a5 5 0 0 0-1.106-1.106C17.625 3 15.749 3 12 3s-5.625 0-6.939.955A5 5 0 0 0 3.955 5.06C3 6.375 3 8.251 3 12s0 5.625.955 6.939a5 5 0 0 0 1.106 1.106C6.375 21 8.251 21 12 21\"/></g>"
        case .monogramP:
            return "<rect x=\"3\" y=\"3\" width=\"18\" height=\"18\" rx=\"4.5\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.65\"/><path d=\"M9.5 17V7.2h3.7a3.2 3.2 0 0 1 0 6.4H9.5\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.9\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
        case .clipboard:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"m17.024 3.034l-.955-.255c-2.7-.72-4.05-1.079-5.113-.468c-1.064.61-1.426 1.953-2.15 4.637l-1.022 3.797c-.724 2.685-1.086 4.027-.471 5.085c.614 1.057 1.964 1.417 4.664 2.136l.954.255c2.7.72 4.05 1.079 5.114.468c1.063-.61 1.425-1.953 2.148-4.637l1.023-3.797c.724-2.685 1.085-4.027.471-5.085s-1.963-1.417-4.664-2.136Z\"/><path d=\"M16.854 7.433c0 .814-.664 1.474-1.483 1.474c-.818 0-1.482-.66-1.482-1.474s.664-1.474 1.482-1.474c.82 0 1.483.66 1.483 1.474Z\"/><path stroke-linecap=\"round\" d=\"m12 20.946l-.952.26c-2.694.733-4.04 1.1-5.102.477c-1.06-.622-1.422-1.99-2.143-4.728l-1.021-3.872c-.722-2.737-1.083-4.106-.47-5.184C2.842 6.966 4 7 5.5 7\"/></g>"
        case .slidersHorizontal:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M3 12h8m3-7h7m-9 14h9M3 5h7m0 0V3m0 2v2M3 19h5m0 0v-2m0 2v2m7-9h6m-6 0v-2m0 2v2\"/>"
        case .search01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"m17 17l4 4m-2-10a8 8 0 1 0-16 0a8 8 0 0 0 16 0\"/>"
        case .sun03:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M17 12a5 5 0 1 1-10 0a5 5 0 0 1 10 0Z\"/><path stroke-linecap=\"round\" d=\"M12 2v1.5m0 17V22m7.07-2.929l-1.06-1.06M5.99 5.989L4.928 4.93M22 12h-1.5m-17 0H2m17.071-7.071l-1.06 1.06M5.99 18.011l-1.06 1.06\"/></g>"
        case .moon02:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M21.5 14.078A8.557 8.557 0 0 1 9.922 2.5C5.668 3.497 2.5 7.315 2.5 11.873a9.627 9.627 0 0 0 9.627 9.627c4.558 0 8.376-3.168 9.373-7.422\"/>"
        case .layout2Column:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M2 12c0-3.69 0-5.534.814-6.841a4.8 4.8 0 0 1 1.105-1.243C5.08 3 6.72 3 10 3h4c3.28 0 4.919 0 6.081.916c.43.338.804.759 1.105 1.243C22 6.466 22 8.31 22 12s0 5.534-.814 6.841a4.8 4.8 0 0 1-1.105 1.243C18.92 21 17.28 21 14 21h-4c-3.28 0-4.919 0-6.081-.916a4.8 4.8 0 0 1-1.105-1.243C2 17.534 2 15.69 2 12Z\"/><path stroke-linejoin=\"round\" d=\"M9.5 3v18\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M5 7h1m-1 3h1\"/></g>"
        case .layoutTop:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M20.5 16.5v-8c0-2.357 0-3.536-.732-4.268C19.035 3.5 17.857 3.5 15.5 3.5h-7c-2.357 0-3.536 0-4.268.732S3.5 6.143 3.5 8.5v8m18.484 4H2.016c-.383 0-.632-.391-.461-.724L3.5 16.5h17l1.945 3.276a.5.5 0 0 1-.46.724\"/>"
        case .cloud:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M17.478 10h.022a4.5 4.5 0 1 1 0 9H7a5 5 0 0 1-.48-9.977M17.478 10q.021-.247.022-.5a5.5 5.5 0 0 0-10.98-.477M17.478 10a5.5 5.5 0 0 1-1.235 3M6.52 9.023Q6.757 9 7 9c1.126 0 2.165.372 3 1\"/>"
        case .cpu:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M4 12c0-3.771 0-5.657 1.172-6.828S8.229 4 12 4s5.657 0 6.828 1.172S20 8.229 20 12s0 5.657-1.172 6.828S15.771 20 12 20s-5.657 0-6.828-1.172S4 15.771 4 12Z\"/><path stroke-linecap=\"round\" d=\"M9.5 2v2m5-2v2m-5 16v2m5-2v2M13 9l-4 4m6 0l-2 2m9-.5h-2m-16-5H2m2 5H2m20-5h-2\"/></g>"
        case .server:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><ellipse cx=\"12\" cy=\"5\" rx=\"8\" ry=\"3\"/><path stroke-linecap=\"round\" d=\"M7 10.842c.602.18 1.274.33 2 .44\"/><path d=\"M20 12c0 1.657-3.582 3-8 3s-8-1.343-8-3\"/><path stroke-linecap=\"round\" d=\"M7 17.842c.602.18 1.274.33 2 .44\"/><path d=\"M20 5v14c0 1.657-3.582 3-8 3s-8-1.343-8-3V5\"/></g>"
        case .flash:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"m5.226 11.33l6.998-8.983c.547-.703 1.573-.266 1.573.67V9.97c0 .56.402 1.015.899 1.015H18.1c.773 0 1.185 1.03.674 1.686l-6.998 8.983c-.547.702-1.573.265-1.573-.671V14.03c0-.56-.403-1.015-.899-1.015H5.9c-.773 0-1.185-1.03-.674-1.686\"/>"
        case .book02:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M15.5 7h-7m3.999 4h-4M20 22H6a2 2 0 0 1-2-2m0 0a2 2 0 0 1 2-2h14V6c0-1.886 0-2.828-.586-3.414S17.886 2 16 2h-6c-2.828 0-4.243 0-5.121.879C4 3.757 4 5.172 4 8z\"/><path d=\"M19.5 18s-1 .763-1 2s1 2 1 2\"/></g>"
        case .refresh:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M20.01 2v3.132a.314.314 0 0 1-.556.201A9.98 9.98 0 0 0 12 2C6.477 2 2 6.477 2 12s4.477 10 10 10s10-4.477 10-10\"/>"
        case .checkmarkCircle02:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M22 12c0-5.523-4.477-10-10-10S2 6.477 2 12s4.477 10 10 10s10-4.477 10-10Z\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"m8 12.5l2.5 2.5L16 9\"/></g>"
        case .tick02:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"m5 14l3.5 3.5L19 6.5\"/>"
        case .cancel01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M19 19L5 5.001M19 5L5 18.999\"/>"
        case .plusSign:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M12 4v16m8-8H4\"/>"
        case .minusSign:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M20 12H4\"/>"
        case .delete02:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M18.852 16.374L19.5 6h-15l.648 10.374c.167 2.666.25 3.999 1.116 4.813S8.466 22 11.137 22h1.726c2.671 0 4.007 0 4.873-.814c.866-.813.949-2.146 1.116-4.812M16 6h5m-5 0l-.622-1.66c-.377-1.005-.566-1.508-.938-1.837a2 2 0 0 0-.39-.27C13.61 2 13.074 2 12 2s-1.61 0-2.05.233a2 2 0 0 0-.39.27c-.372.33-.56.832-.938 1.838L8 6m8 0H8M3 6h5m1.5 5v6m5-6v6\"/>"
        case .settings02:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M15.5 12a3.5 3.5 0 1 1-7 0a3.5 3.5 0 0 1 7 0Z\"/><path stroke-linecap=\"round\" d=\"M21.011 14.097c.522-.141.783-.212.886-.346c.103-.135.103-.351.103-.784v-1.934c0-.433 0-.65-.103-.784s-.364-.205-.886-.345c-1.95-.526-3.171-2.565-2.668-4.503c.139-.533.208-.8.142-.956s-.256-.264-.635-.479l-1.725-.98c-.372-.21-.558-.316-.725-.294s-.356.21-.733.587c-1.459 1.455-3.873 1.455-5.333 0c-.377-.376-.565-.564-.732-.587c-.167-.022-.353.083-.725.295l-1.725.979c-.38.215-.57.323-.635.48c-.066.155.003.422.141.955c.503 1.938-.718 3.977-2.669 4.503c-.522.14-.783.21-.886.345S2 10.6 2 11.033v1.934c0 .433 0 .65.103.784s.364.205.886.346c1.95.526 3.171 2.565 2.668 4.502c-.139.533-.208.8-.142.956s.256.264.635.48l1.725.978c.372.212.558.317.725.295s.356-.21.733-.587c1.46-1.457 3.876-1.457 5.336 0c.377.376.565.564.732.587c.167.022.353-.083.726-.295l1.724-.979c.38-.215.57-.323.635-.48s-.003-.422-.141-.955c-.504-1.937.716-3.976 2.666-4.502Z\"/></g>"
        case .lock:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M12 14.5v3m1-3a1 1 0 1 1-2 0a1 1 0 0 1 2 0M16.5 9V6.5a4.5 4.5 0 1 0-9 0V9\"/><path d=\"M4.268 18.845c.225 1.67 1.608 2.979 3.292 3.056c1.416.065 2.855.099 4.44.099s3.024-.034 4.44-.1c1.684-.076 3.067-1.385 3.292-3.055c.147-1.09.268-2.207.268-3.345s-.121-2.255-.268-3.345c-.225-1.67-1.608-2.979-3.292-3.056A95 95 0 0 0 12 9c-1.585 0-3.024.034-4.44.1c-1.684.076-3.067 1.385-3.292 3.055C4.12 13.245 4 14.362 4 15.5s.121 2.255.268 3.345\"/></g>"
        case .unlock:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M12 14.5v3m1-3a1 1 0 1 1-2 0a1 1 0 0 1 2 0M7.5 9V6.5A4.5 4.5 0 0 1 12 2c1.96 0 3.866 1.252 4.5 3\"/><path d=\"M4.268 18.845c.225 1.67 1.608 2.979 3.292 3.056c1.416.065 2.855.099 4.44.099s3.024-.034 4.44-.1c1.684-.076 3.067-1.385 3.292-3.055c.147-1.09.268-2.207.268-3.345s-.121-2.255-.268-3.345c-.225-1.67-1.608-2.979-3.292-3.056A95 95 0 0 0 12 9c-1.585 0-3.024.034-4.44.1c-1.684.076-3.067 1.385-3.292 3.055C4.12 13.245 4 14.362 4 15.5s.121 2.255.268 3.345\"/></g>"
        case .volumeHigh:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M14 14.814V9.186c0-3.145 0-4.717-.925-5.109c-.926-.391-2.015.72-4.193 2.945c-1.128 1.152-1.771 1.407-3.376 1.407c-1.403 0-2.105 0-2.61.344C1.85 9.487 2.01 10.882 2.01 12s-.159 2.513.888 3.227c.504.344 1.206.344 2.609.344c1.605 0 2.248.255 3.376 1.407c2.178 2.224 3.267 3.336 4.193 2.945c.925-.392.925-1.964.925-5.11M17 9c.625.82 1 1.863 1 3s-.375 2.18-1 3m3-8c1.25 1.366 2 3.106 2 5s-.75 3.634-2 5\"/>"
        case .volumeOff:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M22 22L2 2m15 8c.63.767 1 1.705 1 2.72c0 .444-.071.873-.204 1.28M20 8c1.25 1.23 2 2.795 2 4.5c0 1.416-.517 2.737-1.41 3.848M14 14c0 3.145 0 5.531-.926 5.923c-.926.391-2.016-.72-4.195-2.945c-1.13-1.152-1.773-1.407-3.379-1.407c-1.112 0-2.473.148-3.163-.907C2 14.15 2 13.434 2 12c0-1.433 0-2.15.337-2.664c.69-1.055 2.05-.907 3.163-.907c1.107 0 1.857.01 2.46-.469M14 9.5c0-3.145.026-5.031-.9-5.423c-.77-.326-1.568.39-3.1 1.923\"/>"
        case .textCheck:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-width=\"1.5\"><path stroke-linejoin=\"round\" d=\"M11 16.5s1.5.5 2.25 2.5c0 0 3.573-5.833 6.75-7\"/><path d=\"M4 5h14M4 10h11M4 15h4\"/></g>"
        case .clean:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"m17 9l-6 6m6 0l-6-6m-.429-5h4.473c3.279 0 4.918 0 5.937 1.025S22 7.7 22 11v2c0 3.3 0 4.95-1.019 5.975S18.323 20 15.043 20h-4.472c-1.706 0-2.56 0-3.294-.37c-.735-.369-1.247-1.056-2.27-2.43l-.746-1C2.754 14.178 2 13.167 2 12s.754-2.178 2.26-4.2l.746-1c1.024-1.374 1.536-2.061 2.27-2.43C8.012 4 8.866 4 10.572 4\"/>"
        case .briefcase01:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M2.001 8.5L2 13.997c-.001 3.3-.002 4.951 1.023 5.977S5.698 21 9 21h6c3.3 0 4.949 0 5.974-1.025S22 17.3 22 14.001l.001-5.501m-13.502-2c0-1.404 0-2.107.337-2.611a2 2 0 0 1 .551-.552C9.892 3 10.594 3 12 3c1.404 0 2.106 0 2.61.337a2 2 0 0 1 .553.552c.337.504.337 1.207.337 2.611\"/><path d=\"M3.999 6.5h15.999a2 2 0 0 1 2 2a4 4 0 0 1-4 4H5.999a4 4 0 0 1-4-4a2 2 0 0 1 2-2m6 6v1c0 .465 0 .697.05.888a1.5 1.5 0 0 0 1.061 1.06c.191.052.424.052.889.052s.697 0 .888-.051a1.5 1.5 0 0 0 1.06-1.06c.052-.191.052-.424.052-.889v-1\"/></g>"
        case .translate:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M5 5.828h2.7m3.3 0H9.5m-1.8 0h1.8m-1.8 0V5m1.8.828c-.316 1.131-.98 2.201-1.736 3.141M5.836 11a19 19 0 0 0 1.928-2.03m0 0c-.385-.453-.925-1.184-1.08-1.515m1.08 1.514l1.157 1.203M13.5 19l.833-2m4.167 2l-.833-2m-3.334 0L16 13l1.667 4m-3.334 0h3.334\"/><path stroke-linecap=\"round\" d=\"M14 10V8c0-2.828 0-4.243-.879-5.121C12.243 2 10.828 2 8 2s-4.243 0-5.121.879C2 3.757 2 5.172 2 8s0 4.243.879 5.121C3.757 14 5.172 14 8 14h2\"/><path d=\"M10 16c0-2.828 0-4.243.879-5.121C11.757 10 13.172 10 16 10s4.243 0 5.121.879C22 11.757 22 13.172 22 16s0 4.243-.879 5.121C20.243 22 18.828 22 16 22s-4.243 0-5.121-.879C10 20.243 10 18.828 10 16Z\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M4 16.5c0 1.404 0 2.107.337 2.611a2 2 0 0 0 .552.552C5.393 20 6.096 20 7.5 20M20 7.5c0-1.404 0-2.107-.337-2.611a2 2 0 0 0-.552-.552C18.607 4 17.904 4 16.5 4\"/></g>"
        case .listView:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-width=\"1.5\" d=\"M2 11.4c0-1.158.242-1.4 1.4-1.4h17.2c1.158 0 1.4.242 1.4 1.4v1.2c0 1.158-.242 1.4-1.4 1.4H3.4C2.242 14 2 13.758 2 12.6zm0-8C2 2.242 2.242 2 3.4 2h17.2c1.158 0 1.4.242 1.4 1.4v1.2c0 1.158-.242 1.4-1.4 1.4H3.4C2.242 6 2 5.758 2 4.6zm0 16c0-1.158.242-1.4 1.4-1.4h17.2c1.158 0 1.4.242 1.4 1.4v1.2c0 1.158-.242 1.4-1.4 1.4H3.4C2.242 22 2 21.758 2 20.6z\"/>"
        case .cornerDownLeft:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M11 6h4.5a4.5 4.5 0 1 1 0 9H4\"/><path d=\"M7 12s-3 2.21-3 3s3 3 3 3\"/></g>"
        case .sent:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M21.048 3.053C18.87.707 2.486 6.453 2.5 8.55c.015 2.379 6.398 3.11 8.167 3.607c1.064.299 1.349.604 1.594 1.72c1.111 5.052 1.67 7.566 2.94 7.622c2.027.09 7.972-16.158 5.847-18.447Z\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M11.5 12.5L15 9\"/></g>"
        case .bubbleChat:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path stroke-linecap=\"square\" d=\"M12 21.5A9.5 9.5 0 1 0 2.5 12c0 1.338.164 2.56.619 3.695c.699 1.742.563 3.23-.619 4.805c1.361.664 3.368.642 4.5-.427a9.44 9.44 0 0 0 5 1.427Z\"/><path stroke-linecap=\"round\" d=\"m9.906 11.626l2.052-2.051c.502-.502.752-.753 1.054-.809a1 1 0 0 1 .358 0c.302.056.553.307 1.055.809s.753.753.809 1.055a1 1 0 0 1 0 .358c-.056.302-.307.552-.809 1.054l-2.051 2.052c-.57.57-.856.856-1.219 1.006s-.766.15-1.573.15H8.75v-.832c0-.807 0-1.21.15-1.573s.436-.648 1.006-1.219\"/></g>"
        case .copy01:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M7.5 14.5c0-3.3 0-4.95 1.025-5.975S11.2 7.5 14.5 7.5s4.95 0 5.975 1.025S21.5 11.2 21.5 14.5s0 4.95-1.025 5.975S17.8 21.5 14.5 21.5s-4.95 0-5.975-1.025S7.5 17.8 7.5 14.5\"/><path d=\"M7.5 16.5c-1.396 0-2.095 0-2.656-.196a3.5 3.5 0 0 1-2.148-2.148C2.5 13.595 2.5 12.896 2.5 11.5v-2c0-3.3 0-4.95 1.025-5.975S6.2 2.5 9.5 2.5h2c1.396 0 2.095 0 2.656.196a3.5 3.5 0 0 1 2.148 2.148c.196.561.196 1.26.196 2.656\"/></g>"
        case .alertCircle:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><path d=\"M12 8v4m.125 3.75H12m.25 0a.25.25 0 1 1-.5 0a.25.25 0 0 1 .5 0\"/></g>"
        case .arrowRight01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M9 6s6 4.419 6 6s-6 6-6 6\"/>"
        case .arrowLeft01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M15 6s-6 4.419-6 6s6 6 6 6\"/>"
        case .arrowDown01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M18 9s-4.419 6-6 6s-6-6-6-6\"/>"
        case .arrowUp01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M18 15s-4.42-6-6-6s-6 6-6 6\"/>"
        case .infoCircle:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><path d=\"M12 16v-4m.125-3.75H12m.25 0a.25.25 0 1 0-.5 0a.25.25 0 0 0 .5 0\"/></g>"
        case .shieldCheck:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M18.709 3.495C16.817 2.554 14.5 2 12 2s-4.816.554-6.709 1.495c-.928.462-1.392.693-1.841 1.419S3 6.342 3 7.748v3.49c0 5.683 4.542 8.842 7.173 10.196c.734.377 1.1.566 1.827.566s1.093-.189 1.827-.566C16.457 20.08 21 16.92 21 11.237V7.748c0-1.406 0-2.108-.45-2.834s-.913-.957-1.841-1.419\"/><path d=\"M9 11.5s1.408.252 2 2c0 0 1.5-3 4-4\"/></g>"
        case .key01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M15.5 14.5a6 6 0 1 0-5.47-3.53L2.5 18.5v3h3v-2h2v-2h2l3.53-3.53c.754.34 1.59.53 2.47.53m2-8l-1 1\"/>"
        case .globe:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><path stroke-linejoin=\"round\" d=\"M8 12c0 6 4 10 4 10s4-4 4-10s-4-10-4-10s-4 4-4 10Z\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M21 15H3m18-6H3\"/></g>"
        case .pencilEdit02:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"m16.425 4.605l.99-.99a2.1 2.1 0 0 1 2.97 2.97l-.99.99m-2.97-2.97l-6.66 6.66a3.96 3.96 0 0 0-1.041 1.84L8 16l2.896-.724a3.96 3.96 0 0 0 1.84-1.042l6.659-6.659m-2.97-2.97l2.97 2.97\"/><path stroke-linecap=\"round\" d=\"M19 13.5c0 3.288 0 4.931-.908 6.038a4 4 0 0 1-.554.554C16.43 21 14.788 21 11.5 21H11c-3.771 0-5.657 0-6.828-1.172S3 16.771 3 13v-.5c0-3.287 0-4.931.908-6.038q.25-.304.554-.554C5.57 5 7.212 5 10.5 5\"/></g>"
        case .edit02:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linejoin=\"round\" stroke-width=\"1.5\"><path d=\"M14.074 3.885c.745-.807 1.117-1.21 1.513-1.446a3.1 3.1 0 0 1 3.103-.047c.403.224.787.616 1.555 1.4c.768.785 1.152 1.178 1.37 1.589a3.29 3.29 0 0 1-.045 3.17c-.23.404-.625.785-1.416 1.546l-9.403 9.057c-1.498 1.443-2.247 2.164-3.183 2.53s-1.965.338-4.023.285l-.28-.008c-.626-.016-.94-.024-1.121-.231c-.183-.207-.158-.526-.108-1.164l.027-.346c.14-1.796.21-2.694.56-3.502s.956-1.463 2.166-2.774zM13 4l7 7\"/><path stroke-linecap=\"round\" d=\"M14 22h8\"/></g>"
        case .view:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M21.544 11.045c.304.426.456.64.456.955c0 .316-.152.529-.456.955C20.178 14.871 16.689 19 12 19c-4.69 0-8.178-4.13-9.544-6.045C2.152 12.529 2 12.315 2 12c0-.316.152-.529.456-.955C3.822 9.129 7.311 5 12 5c4.69 0 8.178 4.13 9.544 6.045Z\"/><path d=\"M15 12a3 3 0 1 0-6 0a3 3 0 0 0 6 0Z\"/></g>"
        case .viewOff:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-width=\"1.5\"><path d=\"M22 8s-4 6-10 6S2 8 2 8\"/><path stroke-linejoin=\"round\" d=\"m15 13.5l1.5 2.5m3.5-5l2 2M2 13l2-2m5 2.5L7.5 16\"/></g>"
        case .folder01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M13.666 6.494H16c2.828 0 4.243 0 5.121.88c.879.878.879 2.292.879 5.12V14.5c0 2.828 0 4.243-.879 5.121c-.878.879-2.293.879-5.121.879H8c-2.828 0-4.243 0-5.121-.879C2 18.743 2 17.328 2 14.5V8.992c0-2.338 0-3.507.616-4.313a3 3 0 0 1 .563-.563C3.985 3.5 5.154 3.5 7.492 3.5c.674 0 1.012 0 1.322.104q.125.043.245.101c.293.145.533.382 1.012.857l.777.772c.577.573.866.859 1.232 1.01c.366.15.772.15 1.586.15\"/>"
        case .download01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M3 17c0 .93 0 1.395.102 1.777a3 3 0 0 0 2.121 2.121C5.605 21 6.07 21 7 21h10c.93 0 1.395 0 1.776-.102a3 3 0 0 0 2.122-2.121C21 18.395 21 17.93 21 17m-4.5-5.5S13.186 16 12 16s-4.5-4.5-4.5-4.5M12 15V3\"/>"
        case .upload01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"M3 17c0 .93 0 1.395.102 1.776a3 3 0 0 0 2.121 2.122C5.605 21 6.07 21 7 21h10c.93 0 1.395 0 1.776-.102a3 3 0 0 0 2.122-2.122C21 18.396 21 17.93 21 17m-4.5-9.5S13.186 3 12 3S7.5 7.5 7.5 7.5M12 4v12\"/>"
        case .squareArrowUpRight:
            return "<g fill=\"none\" stroke=\"currentColor\" stroke-width=\"1.5\"><path d=\"M2.5 12c0-4.478 0-6.718 1.391-8.109S7.521 2.5 12 2.5c4.478 0 6.718 0 8.109 1.391S21.5 7.521 21.5 12c0 4.478 0 6.718-1.391 8.109S16.479 21.5 12 21.5c-4.478 0-6.718 0-8.109-1.391S2.5 16.479 2.5 12Z\"/><path stroke-linecap=\"round\" stroke-linejoin=\"round\" d=\"M15 14v-2c0-1.414 0-2.121-.44-2.56C14.122 9 13.415 9 12 9h-2m4 1l-5 5\"/></g>"
        case .wrench01:
            return "<path fill=\"none\" stroke=\"currentColor\" stroke-linecap=\"round\" stroke-linejoin=\"round\" stroke-width=\"1.5\" d=\"m3.744 16.111l4.918-3.513a2 2 0 0 0 .838-1.627V7.5a5 5 0 0 1 5-5H18l-3.019 4.313a1 1 0 0 0 .112 1.28l.814.814a1 1 0 0 0 1.28.112L21.5 6v3.5a5 5 0 0 1-5 5h-3.47a2 2 0 0 0-1.628.838l-3.513 4.918a2.971 2.971 0 1 1-4.145-4.145\"/>"
        }
    }
}

struct HugeIconView: View {
    let icon: HugeIcon
    var size: CGFloat = 16

    var body: some View {
        Image(nsImage: HugeIcons.templateImage(icon, size: size))
            .renderingMode(.template)
            .frame(width: size, height: size)
    }
}
