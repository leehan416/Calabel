import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: generate-app-icon.swift <source.png> <output.icns>")
}

let sourceURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2])
guard
    let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil),
    let sourceImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
else {
    fatalError("Cannot read source app icon")
}

let fileManager = FileManager.default
let iconSetURL = fileManager.temporaryDirectory
    .appendingPathComponent("Calabel-\(UUID().uuidString).iconset", isDirectory: true)
try fileManager.createDirectory(at: iconSetURL, withIntermediateDirectories: true)
defer { try? fileManager.removeItem(at: iconSetURL) }

func writePNG(size: Int, name: String) throws {
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: size * 4,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else { fatalError("Cannot render app icon at size \(size)") }

    context.interpolationQuality = .high
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    context.draw(sourceImage, in: CGRect(x: 0, y: 0, width: size, height: size))
    guard let image = context.makeImage(),
          let destination = CGImageDestinationCreateWithURL(
            iconSetURL.appendingPathComponent(name) as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
          ) else {
        fatalError("Cannot encode app icon: \(name)")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("Cannot finish app icon: \(name)") }
}

let representations: [(size: Int, name: String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1_024, "icon_512x512@2x.png")
]
for representation in representations {
    try writePNG(size: representation.size, name: representation.name)
}

try fileManager.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconSetURL.path, "-o", outputURL.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else {
    fatalError("iconutil failed with exit code \(iconutil.terminationStatus)")
}
