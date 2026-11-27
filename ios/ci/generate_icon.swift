// Run from the ios directory by XcodeGen before generating the project.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let input = URL(fileURLWithPath: "../icon.png")
let output = URL(fileURLWithPath: "LockLex/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
let size = 1024
guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
      image.width == image.height,
      let context = CGContext(data: nil, width: size, height: size,
                              bitsPerComponent: 8, bytesPerRow: size * 4,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
    fatalError("icon.png must be a readable square image")
}
// Preserve the artwork; flatten any transparent corners against black.
// iOS applies its own home-screen icon mask.
context.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
context.fill(CGRect(x: 0, y: 0, width: size, height: size))
context.interpolationQuality = .high
context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
guard let result = context.makeImage(),
      let destination = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("Could not create iOS icon")
}
CGImageDestinationAddImage(destination, result, nil)
guard CGImageDestinationFinalize(destination) else { fatalError("Could not write iOS icon") }
print("Generated 1024 x 1024 opaque iOS app icon")
