// Draws the ProCap app icon (an ice-blue P under an amber roof, on navy) at every size Android, iOS and the web
// build need, from the app's own Audiowide font. Run from app/ after changing the design:
//
//     swift tool/make_app_icon.swift
//
// Colours are the theme's procapNavy, the dark body colour, procapIce and procapAmber (lib/core/theme/app_theme.dart).
import AppKit
import CoreText

let navyTop: UInt32 = 0x1A2E6A, navyBottom: UInt32 = 0x0A1A40, ice: UInt32 = 0xB0C8F8, amber: UInt32 = 0xF6B93B

CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "assets/fonts/Audiowide.ttf") as CFURL, .process, nil)

func color(_ hex: UInt32) -> CGColor {
  CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
          blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func letterP(size: CGFloat) -> CGPath {
  let font = CTFontCreateWithName("Audiowide-Regular" as CFString, size, nil)
  var character: UniChar = 0x50, glyph: CGGlyph = 0
  CTFontGetGlyphsForCharacters(font, &character, &glyph, 1)
  return CTFontCreatePathForGlyph(font, glyph, nil)!
}

/// The mark centred on a canvas of side `side`; `scale` 1 fills a full-bleed icon, smaller keeps it in a safe zone.
/// `tint` draws the whole mark in one colour (Android's themed icon); otherwise P is ice and the roof amber.
func drawMark(_ context: CGContext, side: CGFloat, scale: CGFloat, tint: CGColor? = nil) {
  let unit = side * scale
  let p = letterP(size: unit * 0.56)
  let box = p.boundingBoxOfPath
  let roofRise = unit * 0.14, roofGap = unit * 0.05, line = unit * 0.055
  let markHeight = box.height + roofGap + roofRise + line / 2
  let left = (side - box.width) / 2 - box.minX, bottom = (side - markHeight) / 2 - box.minY
  var move = CGAffineTransform(translationX: left, y: bottom)
  let placed = p.copy(using: &move)!
  let top = placed.boundingBoxOfPath.maxY

  context.addPath(placed)
  context.setFillColor(tint ?? color(ice))
  context.setStrokeColor(tint ?? color(ice))
  context.setLineWidth(unit * 0.012)  // a touch bolder than the font, so it holds up at 48 px
  context.drawPath(using: .fillStroke)

  let roof = CGMutablePath()
  roof.move(to: CGPoint(x: side / 2 - unit * 0.26, y: top + roofGap))
  roof.addLine(to: CGPoint(x: side / 2, y: top + roofGap + roofRise))
  roof.addLine(to: CGPoint(x: side / 2 + unit * 0.26, y: top + roofGap))
  context.addPath(roof)
  context.setStrokeColor(tint ?? color(amber))
  context.setLineWidth(line)
  context.setLineCap(.round)
  context.setLineJoin(.round)
  context.strokePath()
}

func navyBackground(_ context: CGContext, side: CGFloat) {
  let gradient = CGGradient(colorsSpace: nil, colors: [color(navyTop), color(navyBottom)] as CFArray, locations: [0, 1])!
  context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: side), end: CGPoint(x: side, y: 0), options: [])
}

func write(_ path: String, side: Int, opaque: Bool = false, draw: (CGContext, CGFloat) -> Void) {
  let alpha = opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast  // App Store refuses alpha
  let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: alpha.rawValue)!
  context.interpolationQuality = .high
  draw(context, CGFloat(side))
  let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
  try! FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent,
                                           withIntermediateDirectories: true)
  try! png.write(to: URL(fileURLWithPath: path))
}

func fullIcon(_ context: CGContext, _ side: CGFloat) {
  navyBackground(context, side: side)
  drawMark(context, side: side, scale: 1)
}

// iOS: every file the asset catalogue lists, full-bleed and opaque (iOS rounds the corners itself).
let iconSet = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
let catalogue = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: "\(iconSet)/Contents.json")))
for image in (catalogue as! [String: Any])["images"] as! [[String: String]] {
  let points = Double(image["size"]!.split(separator: "x")[0])!, scale = Double(image["scale"]!.dropLast())!
  write("\(iconSet)/\(image["filename"]!)", side: Int(points * scale), opaque: true, draw: fullIcon)
}

// Android: adaptive icon layers (108 dp, the mark inside the 66 dp safe circle) and the themed-icon monochrome layer;
// the background is a gradient drawable. Plain icons for launchers older than Android 8.
let densities: [(String, CGFloat)] = [("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)]
for (density, factor) in densities {
  let res = "android/app/src/main/res/mipmap-\(density)"
  write("\(res)/ic_launcher.png", side: Int(48 * factor)) { context, side in
    context.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: side, height: side),
                           cornerWidth: side * 0.2, cornerHeight: side * 0.2, transform: nil))
    context.clip()
    fullIcon(context, side)
  }
  write("\(res)/ic_launcher_foreground.png", side: Int(108 * factor)) { context, side in
    drawMark(context, side: side, scale: 0.64)
  }
  write("\(res)/ic_launcher_monochrome.png", side: Int(108 * factor)) { context, side in
    drawMark(context, side: side, scale: 0.64, tint: CGColor(gray: 1, alpha: 1))
  }
}

// Web build (the browser demo): favicon, home-screen icons, and maskable icons (the mark sits inside their 80% circle).
write("web/favicon.png", side: 32, draw: fullIcon)
for side in [192, 512] {
  write("web/icons/Icon-\(side).png", side: side, draw: fullIcon)
  write("web/icons/Icon-maskable-\(side).png", side: side) { context, side in
    navyBackground(context, side: side)
    drawMark(context, side: side, scale: 0.8)
  }
}
