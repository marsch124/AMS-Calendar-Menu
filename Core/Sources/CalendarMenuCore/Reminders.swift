import Foundation

// MARK: - The reminder before a call

/// One reminder to put on the Mac: before an event that has a video call link.
public struct CallReminder: Equatable, Sendable {
    /// Stable: the event's own id (which already holds its start), so the same event never gets two reminders.
    public let id: String
    public let title: String
    public let body: String
    public let fire: Date
    public let start: Date
    public let join: URL
}

public enum Reminders {
    /// The minutes the setting offers.
    public static let choices = [5, 10, 15]
    public static let standardMinutes = 10
    /// How far ahead reminders are put on the Mac.
    public static let horizon: TimeInterval = 24 * 3600
    public static let idPrefix = "call-"

    /// The reminders to have on the Mac right now: events with a video call link that start within the next
    /// day, not all-day, whose reminder time is still ahead (an event that starts inside the window, or has
    /// started, gets none). Sorted by reminder time.
    public static func plan(events: [DayEvent], now: Date, minutesBefore: Int, calendar: Calendar) -> [CallReminder] {
        let lead = TimeInterval(max(1, minutesBefore) * 60)
        var seen = Set<String>()
        return events.compactMap { event -> CallReminder? in
            guard !event.allDay, let join = Join.link(event) else { return nil }
            let fire = event.start.addingTimeInterval(-lead)
            guard fire > now, fire <= now.addingTimeInterval(horizon) else { return nil }
            let id = idPrefix + event.id
            guard seen.insert(id).inserted else { return nil }
            return CallReminder(id: id, title: event.title,
                                body: "Starts at \(Clock.time(event.start, calendar)) \u{00B7} \(event.calendarName)",
                                fire: fire, start: event.start, join: join.url)
        }
        .sorted { ($0.fire, $0.id) < ($1.fire, $1.id) }
    }
}
