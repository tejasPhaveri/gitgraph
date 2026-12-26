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
    ctx.setFillColor(color(0x191f28))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(base)
    ctx.clip()
    let fade = CGGradient(colorsSpace: space, colors: [color(0x364654), color(0x19212c), color(0x141720)] as CFArray,
                          locations: [0, 0.56, 1])!
    ctx.drawLinearGradient(fade, start: CGPoint(x: 186, y: 925), end: CGPoint(x: 748, y: 120), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.addPath(base)
    ctx.setStrokeColor(color(0xb2d6eb, 0.21))
    ctx.setLineWidth(9)
    ctx.strokePath()
    let mint = color(0x78ebc7)
    let lilac = color(0xbca3ff)
    let dark = color(0x18232c)
    ctx.setLineCap(.round)
    let weight: CGFloat = px < 48 ? 83 : 70
    func node(_ x: CGFloat, _ y: CGFloat, _ fill: CGColor) {
        let radius: CGFloat = px < 48 ? 105 : 96
        ctx.setFillColor(fill)
        ctx.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        ctx.setFillColor(dark)
        ctx.fillEllipse(in: CGRect(x: x - 43, y: y - 43, width: 86, height: 86))
    }
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -11), blur: 12, color: color(0x020509, 0.45))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setLineWidth(weight)
    ctx.setStrokeColor(lilac)
    ctx.move(to: CGPoint(x: 344, y: 304))
    ctx.addCurve(to: CGPoint(x: 680, y: 720), control1: CGPoint(x: 344, y: 574), control2: CGPoint(x: 680, y: 440))
    ctx.strokePath()
    ctx.setStrokeColor(mint)
    ctx.move(to: CGPoint(x: 344, y: 304))
    ctx.addLine(to: CGPoint(x: 344, y: 720))
    ctx.strokePath()
    node(344, 304, mint)
    node(344, 720, mint)
    node(680, 720, lilac)
    ctx.endTransparencyLayer()
    ctx.restoreGState()
    let out = CGImageDestinationCreateWithURL(target as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(out))
}
for side in [16, 32, 128, 256, 512] {
    render(side, 1)
    render(side, 2)
}
