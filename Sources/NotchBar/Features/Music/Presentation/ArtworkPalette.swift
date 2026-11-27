import AppKit
import ImageIO
import SwiftUI

struct ArtworkPalette: Sendable, Equatable {
    var red: Double
    var green: Double
    var blue: Double

    static func extract(from data: Data) -> ArtworkPalette? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceThumbnailMaxPixelSize: 64] as CFDictionary
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, options) else { return nil }

        let side = 24
        var px = [UInt8](repeating: 0, count: side * side * 4)
        let ok: Bool = px.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: side, height: side, bitsPerComponent: 8,
                                      bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .low
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard ok else { return nil }

        let bins = 18
        var weight = [Double](repeating: 0, count: bins)
        var sumR = weight, sumG = weight, sumB = weight
        var totR = 0.0, totG = 0.0, totB = 0.0

        for i in stride(from: 0, to: px.count, by: 4) {
            let r = Double(px[i]) / 255, g = Double(px[i + 1]) / 255, b = Double(px[i + 2]) / 255
            totR += r; totG += g; totB += b
            let mx = max(r, g, b), mn = min(r, g, b), delta = mx - mn
            let sat = mx == 0 ? 0 : delta / mx
            guard sat > 0.25, mx > 0.2 else { continue }
            var hue: Double
            if mx == r { hue = (g - b) / delta }
            else if mx == g { hue = (b - r) / delta + 2 }
            else { hue = (r - g) / delta + 4 }
            hue /= 6
            if hue < 0 { hue += 1 }
            let bin = min(Int(hue * Double(bins)), bins - 1)
            let w = sat * mx
            weight[bin] += w; sumR[bin] += r * w; sumG[bin] += g * w; sumB[bin] += b * w
        }

        let score = (0..<bins).map { weight[($0 + bins - 1) % bins] + weight[$0] * 2 + weight[($0 + 1) % bins] }
        let pixels = Double(side * side)
        if let best = score.indices.max(by: { score[$0] < score[$1] }), weight[best] > pixels * 0.02 {
            let w = weight[best]
            return ArtworkPalette(red: sumR[best] / w, green: sumG[best] / w, blue: sumB[best] / w)
        }
        return ArtworkPalette(red: totR / pixels, green: totG / pixels, blue: totB / pixels)
    }

    private var hsb: (h: CGFloat, s: CGFloat, b: CGFloat) {
        let c = NSColor(srgbRed: red, green: green, blue: blue, alpha: 1)
        return (c.hueComponent, c.saturationComponent, c.brightnessComponent)
    }

    var background: Color {
        let (h, s, _) = hsb
        let neutral = s < 0.15
        return Color(nsColor: NSColor(hue: h, saturation: min(s, 0.85),
                                      brightness: neutral ? 0.25 : 0.45, alpha: 1))
    }

    var accent: Color {
        let (h, s, b) = hsb
        return Color(nsColor: NSColor(hue: h, saturation: min(s, 0.7),
                                      brightness: max(b, 0.85), alpha: 1))
    }
}
