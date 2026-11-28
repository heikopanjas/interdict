// Renders the placeholder AppIcon: a blue rounded square with a white serif "I".
// Usage: xcrun swiftc scripts/make-placeholder-icon.swift -o .build/make-placeholder-icon && .build/make-placeholder-icon Interdict/Resources/Assets.xcassets/AppIcon.appiconset

import AppKit

struct IconImage {
    let points: Int
    let scale: Int

    var pixels: Int {
        return self.points * self.scale
    }

    var filename: String {
        let suffix = (self.scale == 1) ? "" : "@\(self.scale)x"
        return "icon_\(self.points)x\(self.points)\(suffix).png"
    }
}

let images = [16, 32, 128, 256, 512].flatMap { points in
    return [IconImage(points: points, scale: 1), IconImage(points: points, scale: 2)]
}

func renderIcon(pixels: Int) -> Data? {
    guard
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
    else {
        return nil
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

    // macOS icons leave a margin of about 10% around the rounded body.
    let size = CGFloat(pixels)
    let inset = size * 100 / 1024
    let body = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    NSColor(srgbRed: 0.16, green: 0.30, blue: 0.60, alpha: 1).setFill()
    NSBezierPath(roundedRect: body, xRadius: body.width * 0.225, yRadius: body.width * 0.225).fill()

    let baseFont = NSFont.systemFont(ofSize: body.height * 0.62, weight: .semibold)
    let serifDescriptor = baseFont.fontDescriptor.withDesign(.serif) ?? baseFont.fontDescriptor
    let font = NSFont(descriptor: serifDescriptor, size: body.height * 0.62) ?? baseFont
    let letter = NSAttributedString(string: "I", attributes: [.font: font, .foregroundColor: NSColor.white])
    let letterSize = letter.size()
    letter.draw(at: NSPoint(x: body.midX - letterSize.width / 2, y: body.midY - letterSize.height / 2))

    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("Usage: make-placeholder-icon.swift <AppIcon.appiconset directory>\n".utf8))
    exit(1)
}

let outputDirectory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
do {
    try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
    var entries: [[String: String]] = []
    for image in images {
        guard let data = renderIcon(pixels: image.pixels) else {
            FileHandle.standardError.write(Data("Could not render \(image.filename)\n".utf8))
            exit(1)
        }
        try data.write(to: outputDirectory.appendingPathComponent(image.filename))
        entries.append(["filename": image.filename, "idiom": "mac", "scale": "\(image.scale)x", "size": "\(image.points)x\(image.points)"])
    }
    let contents: [String: Any] = ["images": entries, "info": ["author": "xcode", "version": 1]]
    let json = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    try json.write(to: outputDirectory.appendingPathComponent("Contents.json"))
}
catch {
    FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
    exit(1)
}
