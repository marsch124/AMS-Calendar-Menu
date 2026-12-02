import Foundation

// MARK: - Marked text, handed over by another app (PopClip, Alfred, a Shortcut)

/// Reads a piece of text that was marked in another app into an event, ready for the "New event from text" page.
public enum MarkedText {
    public static let scheme = "amscalendarmenu"
    /// A single line up to this long is read like the add line; anything longer is read like a mail.
    static let lineLimit = 120
    static let textLimit = 20_000

    /// The text inside a link `amscalendarmenu://new?text=…`; nil for any other link or an empty text.
    public static func text(from url: URL) -> String? {
        guard url.scheme?.lowercased() == scheme, url.host?.lowercased() == "new",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let raw = items.first(where: { $0.name == "text" })?.value else { return nil }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : String(text.prefix(textLimit))
    }

    /// One short line ("Lunch with Karin Fri 12:30") is read like the add line: its day and time words are taken out
    /// of the name. Anything else is read like a mail: name = the first line, the time is looked for in the whole
    /// text, a video call link becomes the place, and the whole text is kept in the notes.
    public static func proposal(from marked: String, now: Date, calendar: Calendar, calendarID: String = "") -> MailEventProposal {
        let text = String(marked.trimmingCharacters(in: .whitespacesAndNewlines).prefix(textLimit))
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let join = MailEvent.joinLink(in: Mail(body: text))

        if lines.count == 1, text.count <= lineLimit, join == nil,
           let parsed = AddLine.parse(text, now: now, calendar: calendar) {
            let words = text.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            var left = parsed.title.components(separatedBy: " ")
            // The words the add line took out as day and time, in the order they were written.
            let taken = words.filter { word in
                if let index = left.firstIndex(of: word) { left.remove(at: index); return false }
                return true
            }
            if !taken.isEmpty {
                let edit = EventEdit(title: parsed.title, start: parsed.start, end: parsed.end, allDay: parsed.allDay, calendarID: calendarID)
                return MailEventProposal(edit: edit, join: nil, timeFound: true, readFrom: taken.joined(separator: " "))
            }
        }

        var first = lines.first ?? ""
        if first.count > 80 {
            let cut = String(first.prefix(80))
            first = (cut.lastIndex(of: " ").map { String(cut[..<$0]) } ?? cut) + "\u{2026}"
        }
        var proposal = MailEvent.proposal(from: Mail(subject: first, body: text), now: now, calendar: calendar, calendarID: calendarID)
        if MailEvent.cleanTitle(first).isEmpty { proposal.edit.title = "New event" }
        // Nothing of the marked text is lost: all of it goes into the notes, unless the name already says it all.
        proposal.edit.notes = (lines.count > 1 || text.count > first.count) ? text : ""
        return proposal
    }
}
