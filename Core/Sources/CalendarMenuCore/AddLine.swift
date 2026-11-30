import Foundation

/// What one typed line turned into: the event to save.
public struct ParsedLine: Equatable, Sendable {
    /// The words left over after the day and time words are taken out, in typed order.
    public var title: String
    public var start: Date
    public var end: Date
    /// True when the line had no time: the event covers the whole day.
    public var allDay: Bool

    public init(title: String, start: Date, end: Date, allDay: Bool) {
        self.title = title; self.start = start; self.end = end; self.allDay = allDay
    }
}

/// Turns one typed line such as "Lunch Fri 12" into an event. English and Swedish day and time words, any order.
public enum AddLine {
    // MARK: Word lists

    private static let weekdays: [String: Int] = {   // Monday = 0 ... Sunday = 6
        var m: [String: Int] = [:]
        let lists: [[String]] = [
            ["monday", "mon", "måndag", "mån"],
            ["tuesday", "tue", "tues", "tisdag", "tis"],
            ["wednesday", "wed", "onsdag", "ons"],
            ["thursday", "thu", "thur", "thurs", "torsdag", "tors"],
            ["friday", "fri", "fredag", "fre"],
            ["saturday", "sat", "lördag", "lör"],
            ["sunday", "sun", "söndag", "sön"],
        ]
        for (i, l) in lists.enumerated() { for w in l { m[w] = i } }
        return m
    }()

    private static let months: [String: Int] = {
        var m: [String: Int] = [:]
        let lists: [[String]] = [
            ["jan", "january", "januari"], ["feb", "february", "februari"], ["mar", "march", "mars"],
            ["apr", "april"], ["may", "maj"], ["jun", "june", "juni"], ["jul", "july", "juli"],
            ["aug", "august", "augusti"], ["sep", "sept", "september"], ["oct", "okt", "october", "oktober"],
            ["nov", "november"], ["dec", "december"],
        ]
        for (i, l) in lists.enumerated() { for w in l { m[w] = i + 1 } }
        return m
    }()

    private static let relative: [String: Int] = [
        "today": 0, "idag": 0, "tomorrow": 1, "tmrw": 1, "imorgon": 1, "övermorgon": 2,
    ]
    private static let connectors: Set<String> = ["at", "on", "kl", "kl.", "på", "the", "den"]

    // MARK: Small helpers

    private struct Clock24 { var h: Int; var m: Int }
    private struct TimeHit { var start: Clock24; var end: Clock24?; var length: Int }

    private static func word(_ token: String) -> String {
        token.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ",.;:!"))
    }

    private static func int(_ s: String?) -> Int? { s.flatMap { Int($0) } }

    private static func capture(_ re: NSRegularExpression, _ s: String) -> [String?]? {
        let ns = s as NSString
        guard let m = re.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (1..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? nil : ns.substring(with: r)
        }
    }

    private static let rangeRE = try! NSRegularExpression(pattern: "^(\\d{1,2})(?:[:.](\\d{2}))?[-–](\\d{1,2})(?:[:.](\\d{2}))?$")
    private static let clockRE = try! NSRegularExpression(pattern: "^(\\d{1,2})[:.](\\d{2})$")
    private static let ampmRE = try! NSRegularExpression(pattern: "^(\\d{1,2})(?:[:.](\\d{2}))?(am|pm)$")
    private static let hourHRE = try! NSRegularExpression(pattern: "^(\\d{1,2})h$")
    private static let isoRE = try! NSRegularExpression(pattern: "^(\\d{4})-(\\d{1,2})-(\\d{1,2})$")
    private static let slashRE = try! NSRegularExpression(pattern: "^(\\d{1,2})/(\\d{1,2})$")
    private static let dayNumRE = try! NSRegularExpression(pattern: "^(\\d{1,2})\\.?$")

    private static func valid(_ h: Int, _ m: Int) -> Bool { (0...23).contains(h) && (0...59).contains(m) }

    private static func bareHour(_ token: String) -> Int? {
        guard token.count <= 2, token.allSatisfy({ $0.isASCII && $0.isNumber }), let h = Int(token), h <= 23 else { return nil }
        return h
    }

    private static func ampm(_ h: Int, _ suffix: String) -> Int? {
        guard (1...12).contains(h) else { return nil }
        return suffix == "am" ? h % 12 : h % 12 + 12
    }

    /// A time written as one word ("12:30", "3pm", "15h", "12-13"), or "3 pm" over two words, at index i.
    private static func timeHit(_ tokens: [String], _ i: Int) -> TimeHit? {
        guard i < tokens.count else { return nil }
        let t = tokens[i].lowercased()
        if let c = capture(rangeRE, t), let h1 = int(c[0]), let h2 = int(c[2]) {
            let m1 = int(c[1]) ?? 0, m2 = int(c[3]) ?? 0
            if valid(h1, m1), valid(h2, m2) { return TimeHit(start: Clock24(h: h1, m: m1), end: Clock24(h: h2, m: m2), length: 1) }
            return nil
        }
        if let c = capture(clockRE, t), let h = int(c[0]), let m = int(c[1]), valid(h, m) {
            return TimeHit(start: Clock24(h: h, m: m), end: nil, length: 1)
        }
        if let c = capture(ampmRE, t), let h12 = int(c[0]), let suffix = c[2], let h = ampm(h12, suffix), valid(h, int(c[1]) ?? 0) {
            return TimeHit(start: Clock24(h: h, m: int(c[1]) ?? 0), end: nil, length: 1)
        }
        if let c = capture(hourHRE, t), let h = int(c[0]), valid(h, 0) {
            return TimeHit(start: Clock24(h: h, m: 0), end: nil, length: 1)
        }
        if t.allSatisfy({ $0.isASCII && $0.isNumber }), t.count <= 2, i + 1 < tokens.count,
           let h12 = Int(t), ["am", "pm"].contains(word(tokens[i + 1])), let h = ampm(h12, word(tokens[i + 1])) {
            return TimeHit(start: Clock24(h: h, m: 0), end: nil, length: 2)
        }
        return nil
    }

    private static func makeDate(_ y: Int, _ m: Int, _ d: Int, _ cal: Calendar) -> Date? {
        guard let date = cal.date(from: DateComponents(year: y, month: m, day: d)) else { return nil }
        let back = cal.dateComponents([.year, .month, .day], from: date)
        return back.year == y && back.month == m && back.day == d ? date : nil
    }

    /// The next time day/month comes round, counting today.
    private static func nextOccurrence(month: Int, day: Int, today: Date, _ cal: Calendar) -> Date? {
        let y = cal.component(.year, from: today)
        for year in y...(y + 8) {
            if let d = makeDate(year, month, day, cal), d >= today { return d }
        }
        return nil
    }

    // MARK: Parse

    /// nil when no title is left after taking out the day and time words.
    public static func parse(_ line: String, now: Date, calendar: Calendar, defaultMinutes: Int = 60) -> ParsedLine? {
        let tokens = line.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        let n = tokens.count
        var consumed = Array(repeating: false, count: n)
        let today = calendar.startOfDay(for: now)

        var explicitDate: Date?
        var dayOffset: Int?            // today / tomorrow / the day after
        var weekday: (index: Int, next: Bool)?
        var time: (start: Clock24, end: Clock24?)?
        var dayEnds: [Int] = []        // index just after each day/date word

        func consume(_ from: Int, _ count: Int, dropConnectors: Bool = true) {
            for k in from..<(from + count) { consumed[k] = true }
            guard dropConnectors else { return }
            var j = from - 1
            while j >= 0, !consumed[j], connectors.contains(tokens[j].lowercased()) { consumed[j] = true; j -= 1 }
        }

        var i = 0
        while i < n {
            if consumed[i] { i += 1; continue }
            let raw = tokens[i], w = word(raw), lower = raw.lowercased()

            // Dates
            if explicitDate == nil {
                if let c = capture(isoRE, lower), let y = int(c[0]), let m = int(c[1]), let d = int(c[2]), let date = makeDate(y, m, d, calendar) {
                    explicitDate = date; consume(i, 1); dayEnds.append(i + 1); i += 1; continue
                }
                if let c = capture(slashRE, lower), let d = int(c[0]), let m = int(c[1]),
                   let date = nextOccurrence(month: m, day: d, today: today, calendar) {
                    explicitDate = date; consume(i, 1); dayEnds.append(i + 1); i += 1; continue
                }
                if let c = capture(dayNumRE, lower), let d = int(c[0]), i + 1 < n, let m = months[word(tokens[i + 1])],
                   let date = nextOccurrence(month: m, day: d, today: today, calendar) {
                    explicitDate = date; consume(i, 2); dayEnds.append(i + 2); i += 2; continue
                }
                if let m = months[w], i + 1 < n, let c = capture(dayNumRE, tokens[i + 1]), let d = int(c[0]),
                   let date = nextOccurrence(month: m, day: d, today: today, calendar) {
                    explicitDate = date; consume(i, 2); dayEnds.append(i + 2); i += 2; continue
                }
            }

            // Day words
            if dayOffset == nil && weekday == nil {
                if w == "i", i + 1 < n {
                    let nx = word(tokens[i + 1])
                    let off: Int? = nx == "dag" ? 0 : (nx == "morgon" ? 1 : (nx == "övermorgon" ? 2 : nil))
                    if let off = off { dayOffset = off; consume(i, 2); dayEnds.append(i + 2); i += 2; continue }
                }
                if let off = relative[w] { dayOffset = off; consume(i, 1); dayEnds.append(i + 1); i += 1; continue }
                if w == "next" || w == "nästa", i + 1 < n, let wd = weekdays[word(tokens[i + 1])] {
                    weekday = (wd, true); consume(i, 2); dayEnds.append(i + 2); i += 2; continue
                }
                if let wd = weekdays[w] { weekday = (wd, false); consume(i, 1); dayEnds.append(i + 1); i += 1; continue }
            }

            // Times
            if time == nil {
                if let hit = timeHit(tokens, i) {
                    time = (hit.start, hit.end); consume(i, hit.length); i += hit.length; continue
                }
                if ["kl", "kl.", "at"].contains(lower), i + 1 < n {
                    if let hit = timeHit(tokens, i + 1) {
                        time = (hit.start, hit.end); consume(i, 1 + hit.length); i += 1 + hit.length; continue
                    }
                    if let h = bareHour(tokens[i + 1]) {
                        time = (Clock24(h: h, m: 0), nil); consume(i, 2); i += 2; continue
                    }
                }
            }
            i += 1
        }

        let hasDay = explicitDate != nil || dayOffset != nil || weekday != nil

        // A bare hour right after a day word, or last on the line, once a day word is there.
        if time == nil && hasDay {
            var pick: Int?
            for e in dayEnds where e < n && !consumed[e] && bareHour(tokens[e]) != nil { pick = e; break }
            if pick == nil, n > 0, !consumed[n - 1], bareHour(tokens[n - 1]) != nil { pick = n - 1 }
            if let p = pick, let h = bareHour(tokens[p]) {
                time = (Clock24(h: h, m: 0), nil)
                consume(p, 1, dropConnectors: false)
            }
        }

        let title = (0..<n).filter { !consumed[$0] }.map { tokens[$0] }.joined(separator: " ")
        if title.isEmpty { return nil }

        // Which day
        var day = today
        if let d = explicitDate {
            day = d
        } else if let off = dayOffset {
            day = calendar.date(byAdding: .day, value: off, to: today) ?? today
        } else if let wd = weekday {
            let current = (calendar.component(.weekday, from: today) + 5) % 7   // Monday = 0
            var ahead = (wd.index - current + 7) % 7
            if wd.next { ahead = (wd.index - current) + 7 }
            day = calendar.date(byAdding: .day, value: ahead, to: today) ?? today
        }

        guard let t = time else {
            let next = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
            return ParsedLine(title: title, start: day, end: next, allDay: true)
        }
        guard let start = calendar.date(bySettingHour: t.start.h, minute: t.start.m, second: 0, of: day) else { return nil }
        var end = calendar.date(byAdding: .minute, value: defaultMinutes, to: start) ?? start
        if let e = t.end, let d = calendar.date(bySettingHour: e.h, minute: e.m, second: 0, of: day), d > start { end = d }
        return ParsedLine(title: title, start: start, end: end, allDay: false)
    }

    // MARK: Preview

    /// What will be saved, in words: `Lunch · Fri 4 Dec · 12:00–13:00 · in "Home"`; all-day: `Lunch · Fri 4 Dec · all day · in "Home"`.
    public static func preview(_ parsed: ParsedLine, calendarName: String, calendar: Calendar) -> String {
        let when = parsed.allDay
            ? "all day"
            : "\(Clock.time(parsed.start, calendar))\u{2013}\(Clock.time(parsed.end, calendar))"
        return [parsed.title, Clock.dayLong(parsed.start, calendar), when, "in \"\(calendarName)\""].joined(separator: " \u{00B7} ")
    }
}
