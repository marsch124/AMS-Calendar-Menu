import AppKit

/// The drawing of the menu bar item: the small calendar (the app icon's own drawing, with its three small dots in
/// the top bar) and ONE number below. While something is still planned today that number is the time it starts,
/// the hours big and the minutes small and raised ("18" with a small "00"; in the last hour "40" with a small "m").
/// Otherwise it is today's date. Nothing stands beside the small calendar (his pick 1 of 3, 8 Dec 2026), so the
/// item is always the same width.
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
    /// The time inside the small calendar: the big part (hours, or minutes left), in narrow letters so two digits
    /// and the raised part fit between the page's lines.
    static let bigPoints: CGFloat = 6.6
    /// The small raised part (the minutes of a time, or "m"), and how far it is raised.
    static let smallPoints: CGFloat = 4.4
    static let raise: CGFloat = 1.9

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

    /// The small calendar: the page, two rings, the top bar with its three dots, and one number below:
    /// the time inside (`inside`, a big and a small raised part) when there is one, else today's date number.
    static func mark(day: Int, top: Top, inside: (big: String, small: String) = ("", ""), dark: Bool) -> NSImage {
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
            // The digits' middle sits in the middle of the body: between the top bar (11) and the page's lower
            // edge (20) on the grid.
            // 0.9.1: the digits' INK (not their text box) is centred, across and up-down, in the body.
            let middle = (height - 16.6 * step) / 2 + (15.5 - 3.4) * step - 0.75 // a tad higher (his eye, 2 Dec)
            if inside.big.isEmpty {
                let font = NSFont.systemFont(ofSize: 7, weight: .semibold)
                let text = NSAttributedString(string: "\(day)", attributes: [.font: font, .foregroundColor: ink])
                let glyphs = CTLineGetImageBounds(CTLineCreateWithAttributedString(text), nil)
                text.draw(at: NSPoint(x: width / 2 - (glyphs.minX + glyphs.maxX) / 2,
                                      y: middle - font.ascender + (glyphs.minY + glyphs.maxY) / 2))
            } else {
                // The time: the whole of it is centred across; up-down the BIG digits are centred, the small part
                // stands raised beside them.
                let font = NSFont.systemFont(ofSize: bigPoints, weight: .semibold, width: .condensed)
                let small = NSFont.systemFont(ofSize: smallPoints, weight: .semibold, width: .condensed)
                let big = NSAttributedString(string: inside.big, attributes: [.font: font, .foregroundColor: ink])
                let text = NSMutableAttributedString(attributedString: big)
                text.append(NSAttributedString(string: inside.small, attributes: [
                    .font: small, .foregroundColor: ink, .baselineOffset: raise, .kern: 0.15,
                ]))
                let all = CTLineGetImageBounds(CTLineCreateWithAttributedString(text), nil)
                let digits = CTLineGetImageBounds(CTLineCreateWithAttributedString(big), nil)
                text.draw(at: NSPoint(x: width / 2 - (all.minX + all.maxX) / 2,
                                      y: middle - font.ascender + (digits.minY + digits.maxY) / 2))
            }
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = inside.big.isEmpty ? "Calendar" : "Calendar " + inside.big + " " + inside.small
        return image
    }
}
