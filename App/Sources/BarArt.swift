import AppKit

/// The drawings of the menu bar item: the small calendar (the app icon's own drawing, with its three small dots in
/// the top bar) and the short text beside it as two small thin lines, one over the other ("14:" over "30").
/// The text has the size, weight and line spacing of AMS Mail Menu's time, so the two items look like a pair.
/// The top bar carries colour (his pick 2 of 3, 1 Dec 2026): red while something is still planned today, a mosaic
/// when nothing more is. So the item is a picture with its own colours; its lines and text are drawn black by day
/// and white at night to match the menu bar.
enum BarArt {
    /// What the small calendar's top bar tells.
    enum Top: Equatable {
        /// No colour: the Mac has not allowed the calendars yet.
        case plain
        /// Red: something with a time is still planned today.
        case planned
        /// A mosaic of four colours: nothing more is planned today.
        case free
    }

    /// Every picture is this tall; the menu bar centres it.
    static let height: CGFloat = 18
    /// One step of the icon's 24 grid, in points.
    static let step: CGFloat = 0.92
    /// The line weight in points (the app icon's 1.9 line is made for a big tile; a menu bar line is thinner).
    static let line: CGFloat = 1.15
    /// The room between the small calendar and the text — the same as between Mail Menu's envelope and its time.
    static let gap: CGFloat = 3
    /// How big the text's letters are, and how far its two lines stand apart — the same as in AMS Mail Menu.
    static let textPoints: CGFloat = 7.5
    static let lineHeight: CGFloat = 8.5
    /// How wide the whole item is in the menu bar while it shows the small calendar alone (measured: the picture's
    /// 18 points and the room the Mac puts round every item).
    static let aloneWidth = 26.0

    /// The three small dots in the top bar, on the 24 grid: centre x, centre y, radius — on purpose not in line and
    /// not the same size (his pick 2 for the app icon, 30 Nov 2026). `Tools/make-icon.swift` holds the same numbers.
    static let dots: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [(10.0, 8.75, 0.78), (12.1, 8.2, 0.85), (14.05, 8.95, 0.74)]

    /// The red of a day with something still planned (taken from his picture, 1 Dec 2026).
    static let planned = colour(0xDC6D66)
    /// The mosaic of a day with nothing more planned: four tiles side by side, each with the grid x where it ends
    /// (colours from his mosaic picture; its mint tile is left out — no teal).
    static let mosaic: [(until: CGFloat, colour: NSColor)] = [
        (8.6, colour(0xEC713B)), (12.9, colour(0xE974DB)), (16.6, colour(0x5D99F2)), (21, colour(0xF4DA5E)),
    ]
    /// Where the top bar ends, on the grid (just above the line under it at 11).
    static let topBarEnd: CGFloat = 10.9

    private static func colour(_ hex: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    }

    /// The colour of the lines and the text: the menu bar's own, white on a dark bar and black on a light one.
    static func ink(dark: Bool) -> NSColor { dark ? .white : .black }

    /// The small calendar: the page, two rings, the top bar with its three dots, and today's date number below.
    static func mark(day: Int, top: Top, dark: Bool) -> NSImage {
        // The drawing uses the grid from x 3.6 to 20.4 and from y 3.4 to 20.0.
        let width = ceil(16.8 * step + line + 1)
        let ink = ink(dark: dark)
        let image = NSImage(size: NSSize(width: width, height: height), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.translateBy(x: (width - 16.8 * step) / 2 - 3.6 * step, y: (height - 16.6 * step) / 2 - 3.4 * step)
            context.scaleBy(x: step, y: step)
            let page = NSBezierPath(roundedRect: NSRect(x: 3.6, y: 5.4, width: 16.8, height: 14.6), xRadius: 2.4, yRadius: 2.4)
            // The colour of the top bar first, so the page's line and the rings lie over its edge.
            if top != .plain {
                context.saveGState()
                page.addClip()
                NSBezierPath(rect: NSRect(x: 0, y: 0, width: 24, height: topBarEnd)).addClip()
                if top == .planned {
                    planned.setFill()
                    NSRect(x: 0, y: 0, width: 24, height: 24).fill()
                } else {
                    var from: CGFloat = 0
                    for tile in mosaic {
                        tile.colour.setFill()
                        NSRect(x: from, y: 0, width: tile.until - from, height: 24).fill()
                        from = tile.until
                    }
                }
                context.restoreGState()
            }
            let lines = NSBezierPath()
            lines.append(page)
            // Without colour the top bar is closed by its hand-drawn line; with colour the colour's edge does that.
            if top == .plain { lines.move(to: NSPoint(x: 3.9, y: 11.0)); lines.line(to: NSPoint(x: 20.2, y: 10.8)) }
            lines.move(to: NSPoint(x: 8.1, y: 3.4)); lines.line(to: NSPoint(x: 8.0, y: 6.9))
            lines.move(to: NSPoint(x: 15.9, y: 3.4)); lines.line(to: NSPoint(x: 16.0, y: 6.9))
            lines.lineWidth = line / step
            lines.lineCapStyle = .round
            lines.lineJoinStyle = .round
            ink.setStroke()
            lines.stroke()
            // The three dots: white on the colour, the line colour without it.
            (top == .plain ? ink : NSColor.white).setFill()
            for dot in dots {
                NSBezierPath(ovalIn: NSRect(x: dot.x - dot.r, y: dot.y - dot.r, width: 2 * dot.r, height: 2 * dot.r)).fill()
            }
            context.restoreGState()
            let font = NSFont.systemFont(ofSize: 7, weight: .semibold)
            let text = NSAttributedString(string: "\(day)", attributes: [.font: font, .foregroundColor: ink])
            // The digits' middle sits in the middle of the body: between the top bar (11) and the page's lower
            // edge (20) on the grid.
            // 0.9.1: the digits' INK (not their text box) is centred, across and up-down, in the body.
            let middle = (height - 16.6 * step) / 2 + (15.5 - 3.4) * step - 0.75 // a tad higher (his eye, 2 Dec)
            let glyphs = CTLineGetImageBounds(CTLineCreateWithAttributedString(text), nil)
            text.draw(at: NSPoint(x: width / 2 - (glyphs.minX + glyphs.maxX) / 2,
                                  y: middle - font.ascender + (glyphs.minY + glyphs.maxY) / 2))
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = "Calendar"
        return image
    }

    /// The text as two small thin lines, both starting at the same left edge.
    static func stacked(top: String, bottom: String, dark: Bool) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: textPoints, weight: .light)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink(dark: dark)]
        let upper = NSAttributedString(string: top, attributes: attributes)
        let lower = NSAttributedString(string: bottom, attributes: attributes)
        let width = ceil(max(upper.size().width, lower.size().width))
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            let base = (height - 2 * lineHeight) / 2 + font.descender + 0.5
            if bottom.isEmpty {
                // One word alone stands in the middle.
                upper.draw(at: NSPoint(x: 0, y: base + lineHeight / 2))
            } else {
                lower.draw(at: NSPoint(x: 0, y: base))
                upper.draw(at: NSPoint(x: 0, y: base + lineHeight))
            }
            return true
        }
        image.isTemplate = false
        return image
    }

    /// The whole item as ONE picture: the small calendar and, when there is a text, its two lines beside it.
    static func label(day: Int, top: Top, text: (top: String, bottom: String) = ("", ""), dark: Bool) -> NSImage {
        let calendar = mark(day: day, top: top, dark: dark)
        guard !(text.top.isEmpty && text.bottom.isEmpty) else { return calendar }
        let words = stacked(top: text.top, bottom: text.bottom, dark: dark)
        let image = NSImage(size: NSSize(width: calendar.size.width + gap + words.size.width, height: height), flipped: false) { _ in
            calendar.draw(in: NSRect(origin: .zero, size: calendar.size))
            words.draw(in: NSRect(x: calendar.size.width + gap, y: 0, width: words.size.width, height: height))
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = "Calendar " + text.top + " " + text.bottom
        return image
    }
}
