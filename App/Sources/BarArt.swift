import AppKit

/// The drawings of the menu bar item: the small calendar (the app icon's own drawing, with its three small dots in
/// the top bar) and the short text beside it as two small thin lines, one over the other ("14:" over "30").
/// The text has the size, weight and line spacing of AMS Mail Menu's time, so the two items look like a pair.
/// Everything is one template picture, so the Mac paints it in the menu bar's own colour, day and night.
enum BarArt {
    /// What stands in the lower part of the small calendar.
    enum Body: Equatable {
        /// Today's date number.
        case number(Int)
        /// One filled dot for today, as in the app icon.
        case todayDot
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
    static let aloneWidth = 27.0

    /// The three small dots in the top bar, on the 24 grid: centre x, centre y, radius — on purpose not in line and
    /// not the same size (his pick 2 for the app icon, 30 Nov 2026). `Tools/make-icon.swift` holds the same numbers.
    static let dots: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [(10.0, 8.75, 0.78), (12.1, 8.2, 0.85), (14.05, 8.95, 0.74)]

    /// The small calendar: the page, two rings, the three dots in the top bar, the line under it, and the body.
    static func mark(_ body: Body) -> NSImage {
        // The drawing uses the grid from x 3.6 to 20.4 and from y 3.4 to 20.0.
        let width = ceil(16.8 * step + line + 1)
        let image = NSImage(size: NSSize(width: width, height: height), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            context.translateBy(x: (width - 16.8 * step) / 2 - 3.6 * step, y: (height - 16.6 * step) / 2 - 3.4 * step)
            context.scaleBy(x: step, y: step)
            NSColor.black.set()
            let path = NSBezierPath()
            path.appendRoundedRect(NSRect(x: 3.6, y: 5.4, width: 16.8, height: 14.6), xRadius: 2.4, yRadius: 2.4)
            path.move(to: NSPoint(x: 3.9, y: 11.0)); path.line(to: NSPoint(x: 20.2, y: 10.8))
            path.move(to: NSPoint(x: 8.1, y: 3.4)); path.line(to: NSPoint(x: 8.0, y: 6.9))
            path.move(to: NSPoint(x: 15.9, y: 3.4)); path.line(to: NSPoint(x: 16.0, y: 6.9))
            path.lineWidth = line / step
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.stroke()
            for dot in dots {
                NSBezierPath(ovalIn: NSRect(x: dot.x - dot.r, y: dot.y - dot.r, width: 2 * dot.r, height: 2 * dot.r)).fill()
            }
            switch body {
            case .todayDot:
                NSBezierPath(ovalIn: NSRect(x: 13.6, y: 13.4, width: 3.4, height: 3.4)).fill()
                context.restoreGState()
            case .number(let day):
                context.restoreGState()
                let font = NSFont.systemFont(ofSize: 7, weight: .semibold)
                let text = NSAttributedString(string: "\(day)", attributes: [.font: font, .foregroundColor: NSColor.black])
                // The digits' middle sits in the middle of the body: between the line under the top bar (11)
                // and the page's lower edge (20) on the grid.
                let middle = (height - 16.6 * step) / 2 + (15.5 - 3.4) * step
                text.draw(at: NSPoint(x: (width - text.size().width) / 2, y: middle + font.capHeight / 2 - font.ascender))
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Calendar"
        return image
    }

    /// The text as two small thin lines, both starting at the same left edge.
    static func stacked(top: String, bottom: String) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: textPoints, weight: .light)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.black]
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
        image.isTemplate = true
        return image
    }

    /// The whole item as ONE picture: the small calendar and, when there is a text, its two lines beside it.
    static func label(_ body: Body, top: String = "", bottom: String = "") -> NSImage {
        let calendar = mark(body)
        guard !(top.isEmpty && bottom.isEmpty) else { return calendar }
        let text = stacked(top: top, bottom: bottom)
        let image = NSImage(size: NSSize(width: calendar.size.width + gap + text.size.width, height: height), flipped: false) { _ in
            calendar.draw(in: NSRect(origin: .zero, size: calendar.size))
            text.draw(in: NSRect(x: calendar.size.width + gap, y: 0, width: text.size.width, height: height))
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Calendar " + top + " " + bottom
        return image
    }
}
