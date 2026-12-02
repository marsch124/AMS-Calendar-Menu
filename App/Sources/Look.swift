import SwiftUI
import AppKit

/// The colours and small shared pieces. Each part of the app has its own colour, by day and by night.
enum Look {
    /// Adding an event.
    static let add = dynamic(day: 0x1F8F3A, night: 0x4ADE80)
    /// The month and its week numbers.
    static let month = dynamic(day: 0x2F6FDE, night: 0x6AA5FF)
    /// Today.
    static let today = dynamic(day: 0xC2410C, night: 0xFB923C)
    /// Today's card: sunny yellow.
    static let sunny = dynamic(day: 0xF5B700, night: 0xFACC15)
    /// The soft sand fill under the month, so it stays quiet.
    static let monthFill = dynamic(day: 0xF5ECE0, night: 0x2C2722)
    /// Tomorrow and any other day.
    static let tomorrow = dynamic(day: 0x7C3AED, night: 0xB794F6)
    /// Settings, How it works, What's new.
    static let settings = dynamic(day: 0xBE185D, night: 0xF472B6)
    /// Sundays and Swedish red days in the month.
    static let redDay = dynamic(day: 0xD12B2B, night: 0xFF6B6B)

    static func dynamic(day: Int, night: Int) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: dark ? night : day)
        })
    }

    /// A calendar's own colour from "#RRGGBB".
    static func calendar(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        return Color(nsColor: NSColor(hex: Int(cleaned, radix: 16) ?? 0x2F6FDE))
    }
}

extension NSColor {
    convenience init(hex: Int) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    /// "#RRGGBB"
    var hexString: String {
        guard let c = usingColorSpace(.sRGB) else { return "#2F6FDE" }
        return String(format: "#%02X%02X%02X", Int((c.redComponent * 255).rounded()), Int((c.greenComponent * 255).rounded()),
                      Int((c.blueComponent * 255).rounded()))
    }
}

/// The main button of a screen: always in full colour, never grey — also when the window is not in front.
struct MainButtonStyle: ButtonStyle {
    var color: Color
    /// Less room left and right, for three buttons side by side in the panel.
    var compact = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(.white)
            .padding(.horizontal, compact ? 5 : 12)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(color))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Rectangle())
    }
}

/// A quieter button beside the main one: the part's colour as words on a pale tint.
struct SideButtonStyle: ButtonStyle {
    var color: Color
    var compact = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(color)
            .padding(.horizontal, compact ? 5 : 12)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 7).fill(color.opacity(0.14)))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Rectangle())
    }
}

/// A small full-colour button with one word, on a row of the list ("Join").
struct PillButtonStyle: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(color))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(Capsule())
    }
}
