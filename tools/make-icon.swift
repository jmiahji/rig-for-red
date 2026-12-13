// Draws the Rig for Red app icon: a submarine porthole glowing red on a dark navy squircle.
import AppKit
let out = CommandLine.arguments[1]
let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
let inset: CGFloat = 100
let bg = NSRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
let squircle = NSBezierPath(roundedRect: bg, xRadius: 185, yRadius: 185)
NSGradient(starting: NSColor(red: 0.10, green: 0.11, blue: 0.16, alpha: 1),
           ending: NSColor(red: 0.03, green: 0.03, blue: 0.06, alpha: 1))!.draw(in: squircle, angle: -90)
let c = CGPoint(x: size / 2, y: size / 2)
// porthole ring
let ringR: CGFloat = 290
let ring = NSBezierPath(ovalIn: NSRect(x: c.x - ringR, y: c.y - ringR, width: 2 * ringR, height: 2 * ringR))
NSGradient(starting: NSColor(white: 0.62, alpha: 1), ending: NSColor(white: 0.28, alpha: 1))!.draw(in: ring, angle: -60)
// rivets
for i in 0..<8 {
    let a = CGFloat(i) * .pi / 4 + .pi / 8
    let p = CGPoint(x: c.x + cos(a) * 258, y: c.y + sin(a) * 258)
    NSColor(white: 0.82, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: p.x - 13, y: p.y - 13, width: 26, height: 26)).fill()
}
// red glass
let glassR: CGFloat = 222
let colors = [NSColor(red: 1, green: 0.32, blue: 0.24, alpha: 1).cgColor,
              NSColor(red: 0.78, green: 0.04, blue: 0.04, alpha: 1).cgColor,
              NSColor(red: 0.30, green: 0, blue: 0.02, alpha: 1).cgColor] as CFArray
let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1])!
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: c.x - glassR, y: c.y - glassR, width: 2 * glassR, height: 2 * glassR))
ctx.clip()
ctx.drawRadialGradient(grad, startCenter: CGPoint(x: c.x - 50, y: c.y + 60), startRadius: 0,
                       endCenter: c, endRadius: glassR, options: [])
// glass highlight
NSColor(white: 1, alpha: 0.18).setFill()
NSBezierPath(ovalIn: NSRect(x: c.x - 150, y: c.y + 70, width: 170, height: 95)).fill()
ctx.restoreGState()
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
