import AppKit

// Draw native SF Symbols once at build time for Finder and the launchers.
let symbols = ["Hush": "eye.slash", "settings": "gearshape", "pause": "pause.fill",
               "resume": "play.fill", "quit": "power"]
let root = URL(fileURLWithPath: CommandLine.arguments[1])
for (name, symbol) in symbols {
    let dir = root.appendingPathComponent(name + ".iconset")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let size = CGFloat(points * scale)
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0)!
            let ctx = NSGraphicsContext(bitmapImageRep: rep)!
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = ctx
            let frame = NSRect(x: 0, y: 0, width: size, height: size)
            let tile = frame.insetBy(dx: size * 0.09, dy: size * 0.09)
            NSColor(white: 0.16, alpha: 1).setFill()
            NSBezierPath(roundedRect: tile, xRadius: size * 0.18, yRadius: size * 0.18).fill()
            let config = NSImage.SymbolConfiguration(pointSize: size * 0.38, weight: .medium)
                .applying(.init(paletteColors: [.white]))
            let icon = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)!.withSymbolConfiguration(config)!
            let ratio = size * 0.48 / max(icon.size.width, icon.size.height)
            let rect = NSRect(x: 0, y: 0, width: icon.size.width * ratio, height: icon.size.height * ratio)
            icon.draw(in: rect.offsetBy(dx: frame.midX - rect.midX, dy: frame.midY - rect.midY))
            NSGraphicsContext.restoreGraphicsState()
            let path = "icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"
            try rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(path))
        }
    }
}
