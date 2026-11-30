import Foundation

/// One Swedish public holiday ("red day") on a fixed date of a given year.
public struct Holiday: Equatable, Sendable {
    /// 1...12
    public let month: Int
    /// 1...31
    public let day: Int
    /// The holiday's name in Swedish, e.g. "Juldagen".
    public let name: String

    public init(month: Int, day: Int, name: String) {
        self.month = month; self.day = day; self.name = name
    }
}

/// The Swedish red days, worked out from the rules (no lists to keep up to date).
public enum SwedishHolidays {
    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    /// Easter Sunday of a year in the Gregorian calendar (Meeus/Jones/Butcher), e.g. 2026 gives April 5.
    public static func easter(year: Int) -> (month: Int, day: Int) {
        let a = year % 19, b = year / 100, c = year % 100
        let d = b / 4, e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31
        let day = (h + l - 7 * m + 114) % 31 + 1
        return (month, day)
    }

    /// All 13 red days of a year, sorted by date. Two holidays on the same date both stay in the list.
    public static func redDays(year: Int) -> [Holiday] {
        let e = easter(year: year)
        func fromEaster(_ offset: Int) -> (Int, Int) {
            let base = utc.date(from: DateComponents(year: year, month: e.month, day: e.day))!
            let d = utc.date(byAdding: .day, value: offset, to: base)!
            return (utc.component(.month, from: d), utc.component(.day, from: d))
        }
        /// The first Saturday on or after the given date.
        func saturday(onOrAfterMonth m: Int, day: Int) -> (Int, Int) {
            let start = utc.date(from: DateComponents(year: year, month: m, day: day))!
            let weekday = utc.component(.weekday, from: start)   // Sunday = 1 ... Saturday = 7
            let add = (7 - weekday) % 7
            let d = utc.date(byAdding: .day, value: add, to: start)!
            return (utc.component(.month, from: d), utc.component(.day, from: d))
        }
        let fri = fromEaster(-2), sun = fromEaster(0), mon = fromEaster(1)
        let asc = fromEaster(39), pen = fromEaster(49)
        let mid = saturday(onOrAfterMonth: 6, day: 20)
        let saints = saturday(onOrAfterMonth: 10, day: 31)
        let list: [Holiday] = [
            Holiday(month: 1, day: 1, name: "Nyårsdagen"),
            Holiday(month: 1, day: 6, name: "Trettondedag jul"),
            Holiday(month: fri.0, day: fri.1, name: "Långfredagen"),
            Holiday(month: sun.0, day: sun.1, name: "Påskdagen"),
            Holiday(month: mon.0, day: mon.1, name: "Annandag påsk"),
            Holiday(month: 5, day: 1, name: "Första maj"),
            Holiday(month: asc.0, day: asc.1, name: "Kristi himmelsfärds dag"),
            Holiday(month: pen.0, day: pen.1, name: "Pingstdagen"),
            Holiday(month: 6, day: 6, name: "Sveriges nationaldag"),
            Holiday(month: mid.0, day: mid.1, name: "Midsommardagen"),
            Holiday(month: saints.0, day: saints.1, name: "Alla helgons dag"),
            Holiday(month: 12, day: 25, name: "Juldagen"),
            Holiday(month: 12, day: 26, name: "Annandag jul"),
        ]
        return list.enumerated()
            .sorted { ($0.element.month, $0.element.day, $0.offset) < ($1.element.month, $1.element.day, $1.offset) }
            .map { $0.element }
    }

    /// The red day's name on that date, or nil on an ordinary day. Two holidays on one date are joined with " · ".
    public static func name(year: Int, month: Int, day: Int) -> String? {
        let names = redDays(year: year).filter { $0.month == month && $0.day == day }.map { $0.name }
        return names.isEmpty ? nil : names.joined(separator: " · ")
    }
}
