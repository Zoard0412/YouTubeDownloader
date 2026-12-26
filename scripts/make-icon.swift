// Az alkalmazásikon megrajzolása: swift scripts/make-icon.swift <kimeneti .iconset mappa>
import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func symbol(_ name: String, size: CGFloat, weight: NSFont.Weight, color: NSColor) -> NSImage? {
    let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: 1024, height: 1024)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.interpolationQuality = .high

    // A macOS ikonrács: 824 px-es lekerekített négyzet, körülötte árnyék.
    let rect = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: rect, xRadius: 186, yRadius: 186).cgPath

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: NSColor.black.withAlphaComponent(0.38).cgColor)
    ctx.addPath(shape)
    ctx.setFillColor(NSColor(red: 0.6, green: 0.05, blue: 0.15, alpha: 1).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    let space = CGColorSpaceCreateDeviceRGB()
    let background = CGGradient(colorsSpace: space, colors: [
        NSColor(red: 1.00, green: 0.33, blue: 0.31, alpha: 1).cgColor,
        NSColor(red: 0.90, green: 0.13, blue: 0.20, alpha: 1).cgColor,
        NSColor(red: 0.62, green: 0.04, blue: 0.20, alpha: 1).cgColor,
    ] as CFArray, locations: [0, 0.5, 1])!
    ctx.drawLinearGradient(background, start: CGPoint(x: 140, y: 924), end: CGPoint(x: 884, y: 100), options: [])
    // Finom fény felülről.
    let gloss = CGGradient(colorsSpace: space, colors: [
        NSColor.white.withAlphaComponent(0.22).cgColor,
        NSColor.white.withAlphaComponent(0).cgColor,
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gloss, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 520), options: [])
    ctx.restoreGState()

    // Letöltésnyíl.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: NSColor.black.withAlphaComponent(0.22).cgColor)
    // A szimbólumot a célfelbontáson raszterizáljuk (különben a kis gyorsítótárazott kép nagyítódna fel).
    func drawSymbol(_ name: String, width: CGFloat, weight: NSFont.Weight, dx: CGFloat = 0) {
        guard let image = symbol(name, size: 300, weight: weight, color: .white) else { return }
        let aspect = image.size.height / image.size.width
        var rect = CGRect(x: 512 - width / 2 + dx, y: 512 - width * aspect / 2, width: width, height: width * aspect)
        let scale = CGFloat(px) / 1024
        let hints: [NSImageRep.HintKey: Any] = [.ctm: AffineTransform(scale: scale * 2), .interpolation: NSImageInterpolation.high.rawValue]
        if let cg = image.cgImage(forProposedRect: &rect, context: NSGraphicsContext.current, hints: hints) {
            ctx.draw(cg, in: rect)
        }
    }
    drawSymbol("arrow.down.to.line", width: 400, weight: .bold)
    ctx.restoreGState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let sizes: [(String, Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
]
for (name, px) in sizes {
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name + ".png")
    try! render(px).write(to: url)
}
print("ikon kész: \(outDir)")
