import Foundation

// MARK: - The menu bar

/// What stands beside the small calendar in the menu bar.
public enum BarText {
    /// From this many minutes before an event the bar counts down; earlier it shows the start time.
    public static let countdownFrom = 60

    /// The next event of today that has a time and has not started yet.
    public static func next(events: [DayEvent], now: Date, calendar: Calendar) -> DayEvent? {
        events
            .filter { !$0.allDay && $0.start > now && calendar.isDate($0.start, inSameDayAs: now) }
            .min { ($0.start, $0.title) < ($1.start, $1.title) }
    }

    /// Whole minutes until the event starts, rounded up, never less than 1.
    public static func minutes(to event: DayEvent, now: Date) -> Int {
        max(1, Int((event.start.timeIntervalSince(now) / 60).rounded(.up)))
    }

    /// True when nothing more with a time starts today: the small calendar then shows its mosaic top bar.
    public static func nothingMoreToday(events: [DayEvent], now: Date, calendar: Calendar) -> Bool {
        next(events: events, now: now, calendar: calendar) == nil
    }

    /// "40 min" in the last hour before the next event, "14:30" earlier, and no text at all when nothing more
    /// comes today (his words, 1 Dec 2026: "no date outside the icon if free day" — the date is the number in the calendar).
    public static func text(events: [DayEvent], now: Date, calendar: Calendar) -> String {
        guard let event = next(events: events, now: now, calendar: calendar) else { return "" }
        let m = minutes(to: event, now: now)
        return m <= countdownFrom ? "\(m) min" : Clock.time(event.start, calendar)
    }

    /// The bar text as two small lines, one over the other: "14:" over "30", "40" over "min", "Mon" over "30".
    /// A time splits after its colon (the colon stays on the top line); other texts split at their first space.
    /// A text with neither stays on the top line alone.
    public static func lines(_ text: String) -> (top: String, bottom: String) {
        if let colon = text.firstIndex(of: ":") {
            return (String(text[...colon]), String(text[text.index(after: colon)...]))
        }
        if let space = text.firstIndex(of: " ") {
            return (String(text[..<space]), String(text[text.index(after: space)...]))
        }
        return (text, "")
    }

    /// The words under the pointer: "Dentist · 14:30 · in 40 min", "Dentist · 14:30", or "Nothing more today".
    public static func hover(events: [DayEvent], now: Date, calendar: Calendar) -> String {
        guard let event = next(events: events, now: now, calendar: calendar) else { return "Nothing more today" }
        let m = minutes(to: event, now: now)
        let base = "\(event.title) \u{00B7} \(Clock.time(event.start, calendar))"
        return m <= countdownFrom ? base + " \u{00B7} in \(m) min" : base
    }
}

// MARK: - The month

public struct MonthDay: Equatable, Identifiable, Sendable {
    public var id: Date { date }
    /// The start of the day.
    public let date: Date
    public let number: Int
    /// False for the grey days of the month before and after.
    public let inMonth: Bool
    public let isToday: Bool
    /// A Sunday or a Swedish red day.
    public let isRed: Bool
    /// The red day's name, e.g. "Juldagen".
    public let holiday: String?
}

public struct MonthWeek: Equatable, Identifiable, Sendable {
    public var id: Date { days[0].date }
    /// The ISO week number, as Swedish calendars print it.
    public let number: Int
    /// Monday to Sunday.
    public let days: [MonthDay]
}

public enum MonthGrid {
    public static let weekdayHeads = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    /// The first day of the month that `date` is in.
    public static func firstDay(of date: Date, calendar: Calendar) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? calendar.startOfDay(for: date)
    }

    /// The month `by` months away (−1 = the one before).
    public static func step(_ month: Date, by: Int, calendar: Calendar) -> Date {
        calendar.date(byAdding: .month, value: by, to: firstDay(of: month, calendar: calendar)) ?? month
    }

    /// Every week that has a day of the month in it, Monday to Sunday, with its week number.
    public static func weeks(month: Date, today: Date, calendar: Calendar) -> [MonthWeek] {
        let first = firstDay(of: month, calendar: calendar)
        guard let nextMonth = calendar.date(byAdding: .month, value: 1, to: first),
              var weekStart = calendar.dateInterval(of: .weekOfYear, for: first)?.start else { return [] }
        let monthNumber = calendar.component(.month, from: first)
        var weeks: [MonthWeek] = []
        while weekStart < nextMonth {
            var days: [MonthDay] = []
            for offset in 0..<7 {
                guard let date = calendar.date(byAdding: .day, value: offset, to: weekStart) else { continue }
                let parts = calendar.dateComponents([.year, .month, .day], from: date)
                let holiday = SwedishHolidays.name(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
                days.append(MonthDay(date: date, number: parts.day ?? 0, inMonth: parts.month == monthNumber,
                                     isToday: calendar.isDate(date, inSameDayAs: today),
                                     isRed: offset == 6 || holiday != nil, holiday: holiday))
            }
            weeks.append(MonthWeek(number: calendar.component(.weekOfYear, from: weekStart), days: days))
            guard let following = calendar.date(byAdding: .day, value: 7, to: weekStart) else { break }
            weekStart = following
        }
        return weeks
    }

    /// From the first shown day to the day after the last shown one — the stretch whose events the month needs.
    public static func span(month: Date, calendar: Calendar) -> DateInterval {
        let grid = weeks(month: month, today: month, calendar: calendar)
        guard let start = grid.first?.days.first?.date, let last = grid.last?.days.last?.date,
              let end = calendar.date(byAdding: .day, value: 1, to: last) else {
            return DateInterval(start: month, duration: 0)
        }
        return DateInterval(start: start, end: end)
    }
}

// MARK: - The list of a day and the day after

public struct DaySection: Equatable, Identifiable, Sendable {
    public enum Kind: Sendable { case today, tomorrow, other }
    public var id: Date { day }
    public let day: Date
    public let kind: Kind
    /// "Today · Mon 30 Nov", "Tomorrow · Tue 1 Dec", "Fri 25 Dec · Juldagen"
    public let title: String
    public let rows: [DayEvent]
}

public enum DayList {
    /// The events that touch a day: all-day ones first, then by start time.
    public static func rows(on day: Date, events: [DayEvent], calendar: Calendar) -> [DayEvent] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        return events
            .filter { $0.start < end && $0.end > start }
            .sorted { a, b in
                if a.allDay != b.allDay { return a.allDay }
                return (a.start, a.title) < (b.start, b.title)
            }
    }

    /// The day and the day after it, each with its heading.
    public static func sections(from day: Date, events: [DayEvent], now: Date, calendar: Calendar) -> [DaySection] {
        let first = calendar.startOfDay(for: day)
        let today = calendar.startOfDay(for: now)
        return (0..<2).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: first) else { return nil }
            let distance = calendar.dateComponents([.day], from: today, to: date).day ?? 99
            let kind: DaySection.Kind = distance == 0 ? .today : distance == 1 ? .tomorrow : .other
            var title = Clock.dayLong(date, calendar)
            if kind == .today { title = "Today \u{00B7} " + title }
            if kind == .tomorrow { title = "Tomorrow \u{00B7} " + title }
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            if let holiday = SwedishHolidays.name(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0) {
                title += " \u{00B7} " + holiday
            }
            return DaySection(day: date, kind: kind, title: title, rows: rows(on: date, events: events, calendar: calendar))
        }
    }

    /// True once an event has ended.
    public static func isOver(_ event: DayEvent, now: Date) -> Bool { event.end <= now }

    /// What stands in front of an event's name: "14:30", "all day", or "until 02:00" for one that began the day before.
    public static func timeLabel(_ event: DayEvent, on day: Date, calendar: Calendar) -> String {
        if event.allDay { return "all day" }
        let start = calendar.startOfDay(for: day)
        if event.start >= start { return Clock.time(event.start, calendar) }
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return "" }
        return event.end <= end ? "until " + Clock.time(event.end, calendar) : "all day"
    }

    /// "in 40 min" for the one event the menu bar is counting down to; nil for every other.
    public static func countdown(_ event: DayEvent, events: [DayEvent], now: Date, calendar: Calendar) -> String? {
        guard let next = BarText.next(events: events, now: now, calendar: calendar), next.id == event.id else { return nil }
        let m = BarText.minutes(to: next, now: now)
        return m <= BarText.countdownFrom ? "in \(m) min" : nil
    }

    /// Up to three dots under a day of the month: one per calendar that has something that day.
    public static func dots(on day: Date, events: [DayEvent], calendar: Calendar) -> [String] {
        var colours: [String] = []
        for event in rows(on: day, events: events, calendar: calendar) where !colours.contains(event.colorHex) {
            colours.append(event.colorHex)
            if colours.count == 3 { break }
        }
        return colours
    }

    /// The first line of an event's details: "Mon 30 Nov · 14:30–15:30" or "Mon 30 Nov · all day".
    public static func detailTime(_ event: DayEvent, calendar: Calendar) -> String {
        let day = Clock.dayLong(event.start, calendar)
        if event.allDay { return day + " \u{00B7} all day" }
        return day + " \u{00B7} " + Clock.time(event.start, calendar) + "\u{2013}" + Clock.time(event.end, calendar)
    }
}

// MARK: - A place in sight

/// Where the item sits in the menu bar. A new item lands at the far left, behind the notch when the bar is full.
public enum BarPlace {
    /// The starting place, counted from the right end of the screen.
    public static let home = 447.0
    /// Saved places above this are the Mac's far-left group.
    public static let farLeft = 1000.0
    /// How long the item must be out of sight before it is moved back.
    public static let patience = 10.0

    /// True when the bar has room for `extra` more points: every item to the left moves that far towards the notch,
    /// and the leftmost one (at `leftmost`) must stay clear of it (`limit` = where the room right of the notch begins).
    public static func hasRoom(leftmost: Double, limit: Double, extra: Double) -> Bool {
        leftmost - extra >= limit + 2
    }

    public static func needsRepair(saved: Double?, visible: Bool, unseenSeconds: Double) -> Bool {
        guard let saved, !visible else { return false }
        return saved > farLeft && unseenSeconds >= patience
    }
}
