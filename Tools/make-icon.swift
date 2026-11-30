import CoreGraphics
import Foundation

// Writes App/Resources/AppIcon.icon (the Mac's layered app icon, Icon Composer format): a flat calm blue tile with a
// white hand-drawn calendar page: two rings, the line under the month, and one dot for today.
// The icon fills whatever shape it is given, so the drawn line is turned into one filled outline first.
// Run from the repo:  swift Tools/make-icon.swift
let canvas: CGFloat = 1024, share: CGFloat = 0.62, weight: CGFloat = 1.9
let s = canvas * share / 24, off = (canvas - 24 * s) / 2
var t = CGAffineTransform(translationX: off, y: off).scaledBy(x: s, y: s)
let key = CGMutablePath()
// On the 24 grid, drawn by hand (slightly off true): the page, the line under the month, two rings.
key.addRoundedRect(in: CGRect(x: 3.6, y: 5.4, width: 16.8, height: 14.6), cornerWidth: 2.4, cornerHeight: 2.4, transform: t)
key.move(to: CGPoint(x: 3.9, y: 10.1), transform: t); key.addLine(to: CGPoint(x: 20.2, y: 9.9), transform: t)
key.move(to: CGPoint(x: 8.1, y: 3.4), transform: t); key.addLine(to: CGPoint(x: 8.0, y: 6.9), transform: t)
key.move(to: CGPoint(x: 15.9, y: 3.4), transform: t); key.addLine(to: CGPoint(x: 16.0, y: 6.9), transform: t)
let outline = key.copy(strokingWithWidth: weight * s, lineCap: .round, lineJoin: .round, miterLimit: 4).mutableCopy()!
// Today: one filled dot.
outline.addEllipse(in: CGRect(x: 13.6, y: 13.4, width: 3.4, height: 3.4), transform: t)
var d = ""
func f(_ v: CGFloat) -> String { String(format: "%.2f", v) }
outline.applyWithBlock { e in
    let p = e.pointee.points
    switch e.pointee.type {
    case .moveToPoint: d += "M\(f(p[0].x)) \(f(p[0].y))"
    case .addLineToPoint: d += "L\(f(p[0].x)) \(f(p[0].y))"
    case .addQuadCurveToPoint: d += "Q\(f(p[0].x)) \(f(p[0].y)) \(f(p[1].x)) \(f(p[1].y))"
    case .addCurveToPoint: d += "C\(f(p[0].x)) \(f(p[0].y)) \(f(p[1].x)) \(f(p[1].y)) \(f(p[2].x)) \(f(p[2].y))"
    case .closeSubpath: d += "Z"
    @unknown default: break
    }
}
let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"1024\" height=\"1024\" viewBox=\"0 0 1024 1024\"><path fill=\"#FFFFFF\" fill-rule=\"nonzero\" d=\"\(d)\"/></svg>\n"
let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("App/Resources/AppIcon.icon")
try! FileManager.default.createDirectory(at: root.appendingPathComponent("Assets"), withIntermediateDirectories: true)
try! svg.write(to: root.appendingPathComponent("Assets/mark.svg"), atomically: true, encoding: .utf8)
// #2E62C4, a calm blue (the colour of the month inside the app); the same by day and night, every glass effect off.
let bg = "srgb:0.18039,0.38431,0.76863,1.00000", white = "srgb:1.00000,1.00000,1.00000,1.00000"
let json = """
{
  "fill-specializations": [ { "value": { "solid": "\(bg)" } }, { "appearance": "dark", "value": { "solid": "\(bg)" } } ],
  "groups": [ { "layers": [ { "fill-specializations": [ { "value": { "solid": "\(white)" } }, { "appearance": "dark", "value": { "solid": "\(white)" } } ],
      "glass": false, "image-name": "mark.svg", "name": "Mark" } ],
    "name": "Mark", "blur-material": null, "lighting": "individual", "shadow": { "kind": "none", "opacity": 0 },
    "specular": false, "translucency": { "enabled": false, "value": 0 } } ],
  "supported-platforms": { "squares": [ "macOS" ] }
}
"""
try! json.write(to: root.appendingPathComponent("icon.json"), atomically: true, encoding: .utf8)
print("wrote", root.path)
