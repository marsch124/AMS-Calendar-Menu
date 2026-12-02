import Foundation

// MARK: - A mail, as dropped on the menu bar item

/// The parts of a mail the app needs: its subject, who sent it, when, and its text.
public struct Mail: Equatable, Sendable {
    public var subject: String
    public var sender: String
    /// When it was sent (its "Date:" line); nil when unknown.
    public var sent: Date?
    /// The readable text: the plain part, or the HTML part without its tags.
    public var body: String
    /// Every web link in the mail, also those only inside HTML links (`href`).
    public var links: [String]

    public init(subject: String = "", sender: String = "", sent: Date? = nil, body: String, links: [String] = []) {
        self.subject = subject; self.sender = sender; self.sent = sent; self.body = body; self.links = links
    }
}

public enum MailFile {
    /// Reads a whole mail file (.eml, as Apple Mail hands it over on a drag).
    /// Text that has no mail header lines at all is taken as the body alone (a dragged piece of text).
    public static func parse(_ raw: String) -> Mail {
        let text = raw.replacingOccurrences(of: "\r\n", with: "\n")
        guard looksLikeMail(text) else {
            return Mail(body: text, links: Join.links(in: text).map(\.absoluteString))
        }
        let (headers, rest) = splitHead(text)
        var html: [String] = []
        var plain: [String] = []
        collect(headers: headers, body: rest, plain: &plain, html: &html)
        var links: [String] = []
        for part in html { links += hrefs(in: part) }
        let body = plain.first ?? html.first.map(stripTags) ?? ""
        links += Join.links(in: body).map(\.absoluteString)
        var seen = Set<String>()
        links = links.filter { seen.insert($0).inserted }
        return Mail(subject: decodeWords(headers["subject"] ?? ""),
                    sender: senderName(decodeWords(headers["from"] ?? "")),
                    sent: headers["date"].flatMap(date),
                    body: body, links: links)
    }

    static func looksLikeMail(_ text: String) -> Bool {
        let head = text.prefix(4000).lowercased()
        return head.range(of: "(^|\n)(subject|from|date|received|return-path|message-id|mime-version):", options: .regularExpression) != nil
            && head.range(of: "(^|\n)(subject|from):", options: .regularExpression) != nil
    }

    /// The header lines (names in small letters, folded lines joined) and what follows the first empty line.
    static func splitHead(_ text: String) -> ([String: String], String) {
        let pieces = text.components(separatedBy: "\n\n")
        let head = pieces.first ?? ""
        let rest = pieces.dropFirst().joined(separator: "\n\n")
        var headers: [String: String] = [:]
        var lastName: String?
        for line in head.components(separatedBy: "\n") {
            if let first = line.first, first == " " || first == "\t", let name = lastName {
                headers[name, default: ""] += " " + line.trimmingCharacters(in: .whitespaces)
            } else if let colon = line.firstIndex(of: ":") {
                let name = line[..<colon].lowercased().trimmingCharacters(in: .whitespaces)
                let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                if headers[name] == nil { headers[name] = value }
                lastName = name
            }
        }
        return (headers, rest)
    }

    /// Walks the mail's parts and keeps its readable texts.
    static func collect(headers: [String: String], body: String, plain: inout [String], html: inout [String], depth: Int = 0) {
        guard depth < 8 else { return }
        let type = (headers["content-type"] ?? "text/plain").lowercased()
        if type.hasPrefix("multipart/"), let boundary = parameter("boundary", in: headers["content-type"] ?? "") {
            for chunk in body.components(separatedBy: "--" + boundary).dropFirst() {
                if chunk.hasPrefix("--") { break }
                let trimmed = chunk.hasPrefix("\n") ? String(chunk.dropFirst()) : chunk
                let (partHeaders, partBody) = splitHead(trimmed)
                collect(headers: partHeaders, body: partBody, plain: &plain, html: &html, depth: depth + 1)
            }
            return
        }
        if (headers["content-disposition"] ?? "").lowercased().hasPrefix("attachment") { return }
        let isPlain = type.hasPrefix("text/plain"), isHTML = type.hasPrefix("text/html")
        guard isPlain || isHTML else { return }
        let charset = parameter("charset", in: headers["content-type"] ?? "") ?? "utf-8"
        let decoded = decodeBody(body, encoding: (headers["content-transfer-encoding"] ?? "").lowercased(), charset: charset)
        if isPlain { plain.append(decoded) } else { html.append(decoded) }
    }

    static func parameter(_ name: String, in value: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: name + "\\s*=\\s*(\"([^\"]*)\"|([^;\\s]+))", options: [.caseInsensitive]),
              let match = regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)) else { return nil }
        for group in [2, 3] {
            if let range = Range(match.range(at: group), in: value) { return String(value[range]) }
        }
        return nil
    }

    static func stringEncoding(_ charset: String) -> String.Encoding {
        switch charset.lowercased() {
        case "iso-8859-1", "latin1", "iso-8859-15": return .isoLatin1
        case "windows-1252", "cp1252": return .windowsCP1252
        case "us-ascii", "ascii": return .ascii
        default: return .utf8
        }
    }

    static func decodeBody(_ body: String, encoding: String, charset: String) -> String {
        let target = stringEncoding(charset)
        if encoding.contains("base64") {
            let joined = body.components(separatedBy: .whitespacesAndNewlines).joined()
            guard let data = Data(base64Encoded: joined, options: .ignoreUnknownCharacters) else { return body }
            return String(data: data, encoding: target) ?? String(decoding: data, as: UTF8.self)
        }
        if encoding.contains("quoted-printable") {
            let data = quotedPrintable(body.replacingOccurrences(of: "=\n", with: ""), underscoreIsSpace: false)
            return String(data: data, encoding: target) ?? String(decoding: data, as: UTF8.self)
        }
        return body
    }

    static func quotedPrintable(_ text: String, underscoreIsSpace: Bool) -> Data {
        var bytes: [UInt8] = []
        let chars = Array(text.utf8)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == UInt8(ascii: "="), i + 2 < chars.count,
               let value = UInt8(String(bytes: chars[(i + 1)...(i + 2)], encoding: .ascii) ?? "", radix: 16) {
                bytes.append(value); i += 3; continue
            }
            bytes.append(underscoreIsSpace && c == UInt8(ascii: "_") ? UInt8(ascii: " ") : c)
            i += 1
        }
        return Data(bytes)
    }

    /// "=?UTF-8?B?…?=" and "=?UTF-8?Q?…?=" pieces of a header line, as plain words.
    static func decodeWords(_ value: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "=\\?([^?]+)\\?([bBqQ])\\?([^?]*)\\?=(\\s+(?==\\?))?") else { return value }
        var result = value
        for match in regex.matches(in: value, range: NSRange(value.startIndex..., in: value)).reversed() {
            guard let whole = Range(match.range, in: result), let cs = Range(match.range(at: 1), in: value),
                  let kind = Range(match.range(at: 2), in: value), let text = Range(match.range(at: 3), in: value) else { continue }
            let target = stringEncoding(String(value[cs]))
            let data: Data?
            if value[kind].lowercased() == "b" { data = Data(base64Encoded: String(value[text]), options: .ignoreUnknownCharacters) }
            else { data = quotedPrintable(String(value[text]), underscoreIsSpace: true) }
            if let data, let decoded = String(data: data, encoding: target) { result.replaceSubrange(whole, with: decoded) }
        }
        return result
    }

    /// "Desktop Makes <vladimir@example.com>" → "Desktop Makes".
    static func senderName(_ from: String) -> String {
        if let angle = from.firstIndex(of: "<") {
            let name = from[..<angle].trimmingCharacters(in: CharacterSet(charactersIn: " \""))
            if !name.isEmpty { return name }
            return String(from[from.index(after: angle)...]).trimmingCharacters(in: CharacterSet(charactersIn: "> "))
        }
        return from.trimmingCharacters(in: .whitespaces)
    }

    static func date(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        let cleaned = value.replacingOccurrences(of: "\\s*\\([^)]*\\)\\s*$", with: "", options: .regularExpression)
        for format in ["EEE, d MMM yyyy HH:mm:ss Z", "d MMM yyyy HH:mm:ss Z", "EEE, d MMM yyyy HH:mm Z", "EEE, d MMM yyyy HH:mm:ss zzz"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: cleaned) { return date }
        }
        return nil
    }

    /// Links inside `href="…"` of an HTML text.
    static func hrefs(in html: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: "href\\s*=\\s*[\"']([^\"']+)[\"']", options: [.caseInsensitive]) else { return [] }
        return regex.matches(in: html, range: NSRange(html.startIndex..., in: html)).compactMap {
            Range($0.range(at: 1), in: html).map { String(html[$0]).replacingOccurrences(of: "&amp;", with: "&") }
        }.filter { $0.lowercased().hasPrefix("http") }
    }

    /// HTML as readable text: tags out, line breaks kept, the common entities turned back.
    static func stripTags(_ html: String) -> String {
        var text = html.replacingOccurrences(of: "(?is)<(style|script|head)[^>]*>.*?</\\1>", with: " ", options: .regularExpression)
        text = text.replacingOccurrences(of: "(?i)<br\\s*/?>|</p>|</div>|</tr>|</h[1-6]>", with: "\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        for (entity, sign) in [("&nbsp;", " "), ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&rsquo;", "\u{2019}")] {
            text = text.replacingOccurrences(of: entity, with: sign)
        }
        text = text.replacingOccurrences(of: "[ \\t]+", with: " ", options: .regularExpression)
        return text.replacingOccurrences(of: "\\n\\s*\\n+", with: "\n", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - From a mail to an event

/// What the app read out of a dropped mail, ready for the "New event from mail" page.
public struct MailEventProposal: Equatable, Sendable {
    public var edit: EventEdit
    /// The video call link found, if any (also one hidden behind a mailing service's tracking link).
    public var join: JoinLink?
    /// True when a time was found in the mail; false = the start is only a guess (the next full hour) and must be checked.
    public var timeFound: Bool
    /// What the time was read from, for the page: "1pm ET" or "in 1 hour".
    public var readFrom: String?
}

public enum MailEvent {
    /// Time zones people write after a time, and their names for Apple.
    static let zones: [String: String] = [
        "ET": "America/New_York", "EST": "America/New_York", "EDT": "America/New_York", "EASTERN": "America/New_York",
        "CT": "America/Chicago", "CST": "America/Chicago", "CDT": "America/Chicago", "CENTRAL": "America/Chicago",
        "MT": "America/Denver", "MST": "America/Denver", "MDT": "America/Denver",
        "PT": "America/Los_Angeles", "PST": "America/Los_Angeles", "PDT": "America/Los_Angeles", "PACIFIC": "America/Los_Angeles",
        "GMT": "Europe/London", "BST": "Europe/London", "UK": "Europe/London", "UTC": "UTC",
        "CET": "Europe/Stockholm", "CEST": "Europe/Stockholm", "SWEDISH": "Europe/Stockholm",
        "EET": "Europe/Helsinki", "EEST": "Europe/Helsinki", "AEST": "Australia/Sydney", "AEDT": "Australia/Sydney",
        "IST": "Asia/Kolkata", "JST": "Asia/Tokyo",
    ]

    /// Reads a mail into an event: name = the subject, start = the time in the mail (in the Mac's own time),
    /// one hour long unless the mail gives an end, place = the video call link.
    /// `now` is the moment of the drop; the start is never put in the past by more than a day.
    public static func proposal(from mail: Mail, now: Date, calendar: Calendar, calendarID: String = "") -> MailEventProposal {
        let text = mail.subject + "\n" + mail.body
        let base = mail.sent ?? now
        var start: Date?
        var end: Date?
        var readFrom: String?
        if let found = clockTime(in: text, base: base, calendar: calendar) {
            start = found.start; end = found.end; readFrom = found.words
        } else if let found = relative(in: text, base: base) {
            start = found.start; readFrom = found.words
        } else if let found = detected(in: text, base: base, calendar: calendar) {
            start = found.start; end = found.end; readFrom = found.words
        }
        let timeFound = start != nil
        let begin = start ?? nextFullHour(after: now, calendar: calendar)
        let finish = end.flatMap { $0 > begin ? $0 : nil } ?? begin.addingTimeInterval(3600)
        let join = joinLink(in: mail)
        var notes: [String] = []
        if !mail.sender.isEmpty { notes.append("From the mail of \(mail.sender)" + (mail.subject.isEmpty ? "" : ": \(cleanTitle(mail.subject))")) }
        if let join { notes.append(join.url.absoluteString) }
        let edit = EventEdit(title: cleanTitle(mail.subject).isEmpty ? "Event from mail" : cleanTitle(mail.subject),
                             start: begin, end: finish, calendarID: calendarID,
                             place: join?.url.absoluteString ?? "", notes: notes.joined(separator: "\n"))
        return MailEventProposal(edit: edit, join: join, timeFound: timeFound, readFrom: readFrom)
    }

    /// The subject as an event name: no "Re:"/"Fwd:", no emoji, no "starts in 1 hour" countdown words.
    public static func cleanTitle(_ subject: String) -> String {
        var title = subject
        title = title.replacingOccurrences(of: "^\\s*((re|fw|fwd|sv|vs|aw|wg)\\s*:\\s*)+", with: "", options: [.regularExpression, .caseInsensitive])
        title = String(title.unicodeScalars.filter { !($0.properties.isEmojiPresentation || ($0.properties.isEmoji && $0.value > 0x2000)) || $0.value == 0x20 }.map(Character.init))
        title = title.replacingOccurrences(of: "\u{FE0F}", with: "")
        title = title.replacingOccurrences(of: "\\s*(starts|starting|begins|is live|goes live)\\s+(in|at)\\s+\\S+(\\s+(hours?|hrs?|minutes?|mins?))?\\s*[!.]*\\s*$",
                                           with: "", options: [.regularExpression, .caseInsensitive])
        title = title.replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
        return title.trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—:|·")))
    }

    // MARK: Times

    struct Found { var start: Date; var end: Date?; var words: String }

    /// "1pm ET", "at 13:00 CET", "7:30 PM EST", "1-2pm ET": a clock time, mostly with a time zone.
    /// A date written near it ("December 3", "3 Dec", "Thursday") sets the day; else the mail's own day in that zone.
    static func clockTime(in text: String, base: Date, calendar: Calendar) -> Found? {
        let zoneNames = zones.keys.sorted { $0.count > $1.count }.joined(separator: "|")
        let pattern = "(?<![\\d:])(\\d{1,2})(?:[:.](\\d{2}))?\\s*(am|pm|a\\.m\\.|p\\.m\\.)?" +
            "(?:\\s*(?:-|–|to|until)\\s*(\\d{1,2})(?:[:.](\\d{2}))?\\s*(am|pm|a\\.m\\.|p\\.m\\.)?)?" +
            "\\s*(?:\\(?\\s*(\(zoneNames))\\b\\)?)?"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let whole = NSRange(text.startIndex..., in: text)
        var best: (Found, Int)?
        for match in regex.matches(in: text, range: whole) {
            func group(_ i: Int) -> String? { Range(match.range(at: i), in: text).map { String(text[$0]) } }
            let ampm = group(3)?.lowercased().replacingOccurrences(of: ".", with: "")
            let zoneWord = group(7)?.uppercased()
            // A bare number is no time: it needs am/pm, minutes, or a time zone.
            guard ampm != nil || group(2) != nil || zoneWord != nil else { continue }
            guard var hour = Int(group(1) ?? ""), hour <= 24 else { continue }
            let minute = Int(group(2) ?? "0") ?? 0
            guard minute < 60 else { continue }
            if group(2) == nil && ampm == nil && zoneWord != nil && hour > 24 { continue }
            var endHour = group(4).flatMap { Int($0) }
            let endMinute = Int(group(5) ?? "0") ?? 0
            let endAmpm = group(6)?.lowercased().replacingOccurrences(of: ".", with: "") ?? ampm
            if let a = ampm ?? endAmpm { hour = twelve(hour, a) }
            if let e = endHour, let a = endAmpm { endHour = twelve(e, a) }
            // Years, prices and counts look like numbers too: "2026 ET" is no time.
            if group(2) == nil && ampm == nil && hour > 24 { continue }
            var zone = calendar.timeZone
            if let zoneWord, let id = zones[zoneWord], let tz = TimeZone(identifier: id) { zone = tz }
            var local = calendar
            local.timeZone = zone
            let day = dayNear(match.range, in: text, base: base, calendar: local)
            guard let start = local.date(bySettingHour: hour % 24, minute: minute, second: 0, of: day) else { continue }
            var end: Date?
            if let e = endHour, e <= 24 { end = local.date(bySettingHour: e % 24, minute: endMinute, second: 0, of: day) }
            let words = (Range(match.range, in: text).map { String(text[$0]) } ?? "").trimmingCharacters(in: .whitespaces)
            // A time with a zone beats one without; am/pm beats a plain 24-hour time.
            let score = (zoneWord != nil ? 2 : 0) + (ampm != nil ? 1 : 0)
            if best == nil || score > best!.1 { best = (Found(start: start, end: end, words: words), score) }
        }
        return best?.0
    }

    static func twelve(_ hour: Int, _ ampm: String) -> Int {
        if ampm.hasPrefix("p") { return hour == 12 ? 12 : hour + 12 }
        return hour == 12 ? 0 : hour
    }

    /// The day a time belongs to: a date written within the same line or sentence, or else the mail's own day.
    static func dayNear(_ range: NSRange, in text: String, base: Date, calendar: Calendar) -> Date {
        let ns = text as NSString
        let lineRange = ns.lineRange(for: range)
        let line = ns.substring(with: lineRange)
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) {
            for match in detector.matches(in: line, range: NSRange(location: 0, length: (line as NSString).length)) {
                guard let date = match.date else { continue }
                let piece = (line as NSString).substring(with: match.range).lowercased()
                // Only a real date in the line moves the day: a weekday or a month name or a day number with a dot/slash.
                let hasDay = piece.range(of: "(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec|mon|tue|wed|thu|fri|sat|sun|today|tomorrow|\\d+[./-]\\d+)", options: .regularExpression) != nil
                // "today" and "tomorrow" count from the mail's own day, not from the day the Mac reads it.
                if piece.contains("today") { return calendar.startOfDay(for: base) }
                if piece.contains("tomorrow") {
                    return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: base)) ?? calendar.startOfDay(for: base)
                }
                if hasDay {
                    let parts = calendar.dateComponents([.year, .month, .day], from: date)
                    if let day = calendar.date(from: parts) { return day }
                }
            }
        }
        return calendar.startOfDay(for: base)
    }

    /// "starts in 1 hour", "in 30 minutes", "in an hour": the mail's sent time plus that, to the nearest 5 minutes.
    static func relative(in text: String, base: Date) -> Found? {
        let pattern = "\\bin\\s+(an?|one|two|three|\\d+(?:[.,]5)?)\\s*(hours?|hrs?|h|minutes?|mins?)\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let amountRange = Range(match.range(at: 1), in: text), let unitRange = Range(match.range(at: 2), in: text),
              let words = Range(match.range, in: text) else { return nil }
        let words_ = ["a": 1.0, "an": 1, "one": 1, "two": 2, "three": 3]
        let amountText = text[amountRange].lowercased().replacingOccurrences(of: ",", with: ".")
        guard let amount = words_[amountText] ?? Double(amountText) else { return nil }
        let minutes = text[unitRange].lowercased().hasPrefix("m") ? amount : amount * 60
        guard minutes > 0, minutes <= 24 * 60 else { return nil }
        let raw = base.addingTimeInterval(minutes * 60)
        let rounded = (raw.timeIntervalSinceReferenceDate / 300).rounded() * 300
        return Found(start: Date(timeIntervalSinceReferenceDate: rounded), end: nil, words: String(text[words]))
    }

    /// Apple's own date finder, for "on December 3 at 7pm" and the like (in the Mac's own time zone).
    static func detected(in text: String, base: Date, calendar: Calendar) -> Found? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) else { return nil }
        let ns = text as NSString
        for match in detector.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            guard let date = match.date else { continue }
            let piece = ns.substring(with: match.range)
            // Only one with a time of day; a bare date is no start time.
            guard piece.range(of: "\\d{1,2}([:.]\\d{2}|\\s*(am|pm))", options: [.regularExpression, .caseInsensitive]) != nil else { continue }
            guard date > base.addingTimeInterval(-86_400) else { continue }
            let end = match.duration > 0 ? date.addingTimeInterval(match.duration) : nil
            return Found(start: date, end: end, words: piece)
        }
        return nil
    }

    static func nextFullHour(after now: Date, calendar: Calendar) -> Date {
        let hourStart = calendar.dateInterval(of: .hour, for: now)?.start ?? now
        return hourStart.addingTimeInterval(3600)
    }

    // MARK: The video call link

    /// The first video call link in the mail. Mailing services hide links behind their own counting links;
    /// those carry the real link inside (as base64 in the path, or in a "url=" part), and it is taken out.
    public static func joinLink(in mail: Mail) -> JoinLink? {
        var candidates: [String] = []
        for link in mail.links { candidates.append(link); candidates += hidden(in: link) }
        candidates += Join.links(in: mail.body).map(\.absoluteString)
        for candidate in candidates {
            if let found = Join.link(url: candidate, place: nil, notes: nil) { return found }
        }
        return nil
    }

    /// Links hidden inside a tracking link.
    static func hidden(in link: String) -> [String] {
        guard let url = URL(string: link) else { return [] }
        var found: [String] = []
        for piece in url.pathComponents + (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.compactMap(\.value) ?? []) {
            if let plain = piece.removingPercentEncoding, plain.lowercased().hasPrefix("http") { found.append(plain); continue }
            var b64 = piece.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
            while b64.count % 4 != 0 { b64 += "=" }
            if piece.count >= 16, let data = Data(base64Encoded: b64), let text = String(data: data, encoding: .utf8), text.lowercased().hasPrefix("http") {
                found.append(text)
            }
        }
        return found
    }
}
