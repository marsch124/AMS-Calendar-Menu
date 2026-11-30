import Foundation

/// One event as the screens need it — a plain copy, so the rules never touch Apple's calendar store.
public struct DayEvent: Equatable, Identifiable, Sendable {
    public var id: String
    public var title: String
    public var start: Date
    public var end: Date
    public var allDay: Bool
    public var calendarID: String
    public var calendarName: String
    /// "#RRGGBB"
    public var colorHex: String
    public var place: String?
    public var notes: String?
    /// The event's own link field, when it has one.
    public var link: String?
    /// The name the Mac's calendars know the event by; nil for invented ones.
    public var sourceID: String?
    /// True for an event that comes again (every week, every year …).
    public var repeats: Bool
    /// False for birthdays, holidays, subscribed calendars and other people's invitations.
    public var canChange: Bool

    public init(id: String, title: String, start: Date, end: Date, allDay: Bool = false, calendarID: String = "",
                calendarName: String = "", colorHex: String = "#2F6FDE", place: String? = nil, notes: String? = nil,
                link: String? = nil, sourceID: String? = nil, repeats: Bool = false, canChange: Bool = true) {
        self.id = id; self.title = title; self.start = start; self.end = end; self.allDay = allDay
        self.calendarID = calendarID; self.calendarName = calendarName; self.colorHex = colorHex
        self.place = place; self.notes = notes
        self.link = link; self.sourceID = sourceID; self.repeats = repeats; self.canChange = canChange
    }
}

/// One of the Mac's calendars, for Settings.
public struct CalendarInfo: Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    /// The account it belongs to, e.g. "iCloud".
    public var account: String
    public var colorHex: String
    /// False for calendars nobody can add to (holidays, birthdays, subscribed ones).
    public var canAdd: Bool

    public init(id: String, name: String, account: String, colorHex: String, canAdd: Bool) {
        self.id = id; self.name = name; self.account = account; self.colorHex = colorHex; self.canAdd = canAdd
    }
}

public enum Clock {
    /// The calendar every rule counts with: Monday first, ISO week numbers, the Mac's own time zone.
    public static func calendar(timeZone: TimeZone = .current) -> Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = timeZone
        c.locale = Locale(identifier: "en_GB")
        return c
    }

    public static func formatter(_ format: String, _ calendar: Calendar) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = format
        return f
    }

    /// "14:30"
    public static func time(_ date: Date, _ calendar: Calendar) -> String { formatter("HH:mm", calendar).string(from: date) }
    /// "Mon 30"
    public static func dayShort(_ date: Date, _ calendar: Calendar) -> String { formatter("EEE d", calendar).string(from: date) }
    /// "Mon 30 Nov"
    public static func dayLong(_ date: Date, _ calendar: Calendar) -> String { formatter("EEE d MMM", calendar).string(from: date) }
    /// "November 2026" — the year is text, so it can never be shown as "2 026".
    public static func monthTitle(_ date: Date, _ calendar: Calendar) -> String { formatter("MMMM yyyy", calendar).string(from: date) }
}
