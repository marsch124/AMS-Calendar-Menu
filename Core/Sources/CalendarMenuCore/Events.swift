import Foundation

// MARK: - Joining a video call

/// A video call an event carries: where a click on "Join" goes.
public struct JoinLink: Equatable, Sendable {
    public let url: URL
    /// "Zoom", "Teams", "Meet" …
    public let service: String
}

public enum Join {
    /// The services whose links count as a video call, by the end of the link's host name.
    static let services: [(host: String, name: String)] = [
        ("zoom.us", "Zoom"), ("zoom.com", "Zoom"), ("teams.microsoft.com", "Teams"), ("teams.live.com", "Teams"),
        ("meet.google.com", "Meet"), ("facetime.apple.com", "FaceTime"), ("webex.com", "Webex"), ("whereby.com", "Whereby"),
        ("gotomeeting.com", "GoTo"), ("gotomeet.me", "GoTo"), ("meet.jit.si", "Jitsi"), ("join.skype.com", "Skype"),
        ("chime.aws", "Chime"), ("bluejeans.com", "BlueJeans"),
    ]

    /// The first video call link of an event: its own link field first, then its place, then its notes.
    public static func link(_ event: DayEvent) -> JoinLink? { link(url: event.link, place: event.place, notes: event.notes) }

    public static func link(url: String?, place: String?, notes: String?) -> JoinLink? {
        for text in [url, place, notes].compactMap({ $0 }) {
            for candidate in links(in: text) {
                guard let host = candidate.host?.lowercased() else { continue }
                if let service = services.first(where: { host == $0.host || host.hasSuffix("." + $0.host) }) {
                    return JoinLink(url: candidate, service: service.name)
                }
            }
        }
        return nil
    }

    /// Every web link in a text, without the brackets and full stops people put around them.
    static func links(in text: String) -> [URL] {
        guard let pattern = try? NSRegularExpression(pattern: "https?://[^\\s<>\"')\\]]+", options: [.caseInsensitive]) else { return [] }
        let whole = NSRange(text.startIndex..., in: text)
        return pattern.matches(in: text, range: whole).compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            var found = String(text[range])
            while let last = found.last, ".,;:!?".contains(last) { found.removeLast() }
            return URL(string: found)
        }
    }
}

// MARK: - Changing an event

/// What the "Change event" page holds while it is open.
public struct EventEdit: Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var allDay: Bool
    public var calendarID: String
    public var place: String
    public var notes: String

    public init(title: String, start: Date, end: Date, allDay: Bool = false, calendarID: String = "", place: String = "", notes: String = "") {
        self.title = title; self.start = start; self.end = end; self.allDay = allDay
        self.calendarID = calendarID; self.place = place; self.notes = notes
    }

    public init(from event: DayEvent) {
        self.init(title: event.title, start: event.start, end: event.end, allDay: event.allDay, calendarID: event.calendarID,
                  place: event.place ?? "", notes: event.notes ?? "")
    }

    /// Why it cannot be saved; nil when it can.
    public func problem(calendar: Calendar) -> String? {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Give the event a name." }
        let wrongOrder = allDay ? calendar.startOfDay(for: end) < calendar.startOfDay(for: start) : end <= start
        return wrongOrder ? "It ends before it starts." : nil
    }

    /// Moving the start moves the end along, so the event keeps its length.
    public mutating func moveStart(to newStart: Date) {
        let length = end.timeIntervalSince(start)
        start = newStart
        end = newStart.addingTimeInterval(length)
    }

    /// The start and end as the calendar keeps them: an all-day event runs from the first second of its
    /// first day to the last second of its last day.
    public func times(calendar: Calendar) -> (start: Date, end: Date) {
        guard allDay else { return (start, end) }
        let first = calendar.startOfDay(for: start)
        let lastDay = calendar.startOfDay(for: max(end, start))
        let after = calendar.date(byAdding: .day, value: 1, to: lastDay) ?? lastDay.addingTimeInterval(86_400)
        return (first, after.addingTimeInterval(-1))
    }

    /// Switching "All day" off gives a day-long event an hour at 09:00, so it does not run 24 hours.
    public mutating func setAllDay(_ on: Bool, calendar: Calendar) {
        guard on != allDay else { return }
        allDay = on
        if !on {
            let day = calendar.startOfDay(for: start)
            start = calendar.date(byAdding: .hour, value: 9, to: day) ?? day
            end = start.addingTimeInterval(3600)
        }
    }
}

// MARK: - The key that opens the panel

/// Keys pressed together, e.g. Control + Option + C.
public struct KeyCombo: Equatable, Sendable, Codable {
    /// The Mac's number of the key.
    public var keyCode: UInt32
    /// What is printed on the key: "C", "Space" …
    public var key: String
    public var control: Bool
    public var option: Bool
    public var shift: Bool
    public var command: Bool

    public init(keyCode: UInt32, key: String, control: Bool = false, option: Bool = false, shift: Bool = false, command: Bool = false) {
        self.keyCode = keyCode; self.key = key
        self.control = control; self.option = option; self.shift = shift; self.command = command
    }

    /// Control + Option + C.
    public static let standard = KeyCombo(keyCode: 8, key: "C", control: true, option: true)

    /// "⌃⌥C", in the order the Mac's own menus print the signs.
    public var label: String {
        (control ? "\u{2303}" : "") + (option ? "\u{2325}" : "") + (shift ? "\u{21E7}" : "") + (command ? "\u{2318}" : "") + key
    }

    /// Without Control, Option or Command, ordinary typing would set it off.
    public var isUsable: Bool { !key.isEmpty && (control || option || command) }
}
