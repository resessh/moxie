// アプリアイコンを描いて PNG に書き出す。使い方: swift scripts/make-app-icon.swift <出力先.png>
import AppKit

let side: CGFloat = 1024
let cream = NSColor(srgbRed: 1.0, green: 0xFD / 255, blue: 0xF4 / 255, alpha: 1)
let green = NSColor(srgbRed: 0x2F / 255, green: 0x8F / 255, blue: 0x63 / 255, alpha: 1)
let paleGreen = NSColor(srgbRed: 0x9C / 255, green: 0xCB / 255, blue: 0xB3 / 255, alpha: 1)
let ink = NSColor(srgbRed: 0x1B / 255, green: 0x23 / 255, blue: 0x30 / 255, alpha: 1)
let vermilion = NSColor(srgbRed: 0xC9 / 255, green: 0x2A / 255, blue: 0x1E / 255, alpha: 1)

// アイコンに透過があると App Store の検証で弾かれるので、アルファを持たない画像に描く。
let context = CGContext(
    data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)

cream.setFill()
NSRect(x: 0, y: 0, width: side, height: side).fill()

// 田字格
let cell = NSRect(x: 152, y: 152, width: 720, height: 720)
let guides = NSBezierPath()
guides.move(to: NSPoint(x: cell.minX, y: cell.midY))
guides.line(to: NSPoint(x: cell.maxX, y: cell.midY))
guides.move(to: NSPoint(x: cell.midX, y: cell.minY))
guides.line(to: NSPoint(x: cell.midX, y: cell.maxY))
guides.lineWidth = 8
guides.setLineDash([28, 22], count: 2, phase: 0)
paleGreen.setStroke()
guides.stroke()
let border = NSBezierPath(rect: cell)
border.lineWidth = 20
green.setStroke()
border.stroke()

let character = NSAttributedString(
    string: "默",
    attributes: [.font: NSFont(name: "STSongti-SC-Bold", size: 560)!, .foregroundColor: ink]
)
let size = character.size()
character.draw(at: NSPoint(x: cell.midX - size.width / 2, y: cell.midY - size.height / 2 + 34))

// 隅の朱印
let seal = NSRect(x: -86, y: -86, width: 172, height: 172)
let transform = NSAffineTransform()
transform.translateX(by: 852, yBy: 172)
transform.rotate(byDegrees: 9)
transform.concat()
vermilion.setFill()
NSBezierPath(roundedRect: seal, xRadius: 44, yRadius: 44).fill()

NSGraphicsContext.current?.flushGraphics()
let destination = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, "public.png" as CFString, 1, nil
)!
CGImageDestinationAddImage(destination, context.makeImage()!, nil)
guard CGImageDestinationFinalize(destination) else { fatalError("PNG を書き出せませんでした") }
