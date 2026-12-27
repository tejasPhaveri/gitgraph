// Build-time drawing only. The executable and desktop UI are written in Blood.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ n: Int, _ alpha: CGFloat = 1) -> CGColor {
    let channels = [16, 8, 0].map { CGFloat((n >> $0) & 255) / 255 }
    return CGColor(colorSpace: space, components: channels + [alpha])!
}
func render(_ size: Int, _ scale: Int) {
    let px = size * scale
    let suffix = scale == 1 ? "" : "@2x"
    let target = output.appendingPathComponent("icon_\(size)x\(size)\(suffix).png")
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 4 * px,
                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    let base = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                      cornerWidth: 190, cornerHeight: 190, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 27, color: color(0x030709, 0.34))
    ctx.addPath(base)
    ctx.setFillColor(color(0x1a1a1a))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(base)
    ctx.clip()
    // The mark is drawn on a 128-unit square with y running down, as in style.blood.
    ctx.translateBy(x: 100, y: 924)
    ctx.scaleBy(x: 824.0 / 128, y: -824.0 / 128)
    // The Dock draws the tile about 41 pixels wide on a standard display. There, lines three
    // pixels wide and dots nine wide, centred on whole pixels, keep hard edges. So smaller
    // images snap to that grid. Larger ones keep the mark's exact shape.
    let snap = px <= 256
    let pixel: CGFloat = 128 / 41
    let weight = snap ? 3 * pixel : 8.5
    let radius = snap ? 4.5 * pixel : 11
    let left = snap ? 8.5 * pixel : 28, right = snap ? 32.5 * pixel : 100
    let top = snap ? 6.5 * pixel : 18, low = snap ? 35.5 * pixel : 110, across = snap ? 27.5 * pixel : 87.5
    func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
    func line(_ ink: Int, _ from: CGPoint, _ to: CGPoint) {
        ctx.setStrokeColor(color(ink))
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()
    }
    ctx.setLineWidth(weight)
    line(0x808080, at(left, -4), at(left, 64))
    line(0x0085d9, at(left, 64), at(left, 132))
    line(0xd9008f, at(64, top), at(64, 132))
    line(0x00d90a, at(right, low), at(right, 132))
    ctx.move(to: at(left, 64))
    ctx.addCurve(to: at(left + 22, across), control1: at(left, 80), control2: at(left + 8, across))
    ctx.addLine(to: at(right - 22, across))
    ctx.addCurve(to: at(right, low), control1: at(right - (snap ? 5 : 8), across), control2: at(right, snap ? 92 : 96))
    ctx.strokePath()
    for (x, y, ink) in [(left, 64, 0x0085d9), (64, top, 0xd9008f), (right, low, 0x00d90a)] as [(CGFloat, CGFloat, Int)] {
        for (r, fill) in [(radius + (snap ? 0 : 1.4), 0x1a1a1a), (radius, ink)] {
            ctx.setFillColor(color(fill))
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        }
    }
    ctx.restoreGState()
    ctx.addPath(base)
    ctx.setStrokeColor(color(0xffffff, 0.12))
    ctx.setLineWidth(6)
    ctx.strokePath()
    let out = CGImageDestinationCreateWithURL(target as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(out))
}
for side in [16, 32, 128, 256, 512] {
    render(side, 1)
    render(side, 2)
}
