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
    /// True for the second notification, at the start time ("Starts now").
    public let atStart: Bool
}

public enum Reminders {
    /// The minutes the setting offers.
    public static let choices = [5, 10, 15]
    public static let standardMinutes = 10
    /// How far ahead reminders are put on the Mac.
    public static let horizon: TimeInterval = 24 * 3600
    public static let idPrefix = "call-"
    /// The "starts now" notification at the start time: its own id, so it never doubles the one before.
    public static let nowPrefix = "callnow-"
    public static let prefixes = [idPrefix, nowPrefix]
    /// The event's own id inside a reminder id (either kind).
    public static func eventID(of id: String) -> String {
        for prefix in prefixes where id.hasPrefix(prefix) { return String(id.dropFirst(prefix.count)) }
        return id
    }

    /// The reminders to have on the Mac right now: events with a video call link that start within the next
    /// day, not all-day, whose reminder time is still ahead (an event that starts inside the window, or has
    /// started, gets none). Sorted by reminder time.
    public static func plan(events: [DayEvent], now: Date, minutesBefore: Int, alsoAtStart: Bool = true, calendar: Calendar) -> [CallReminder] {
        let lead = TimeInterval(max(1, minutesBefore) * 60)
        var seen = Set<String>()
        var out: [CallReminder] = []
        for event in events {
            guard !event.allDay, let join = Join.link(event) else { continue }
            let limit = now.addingTimeInterval(horizon)
            let fire = event.start.addingTimeInterval(-lead)
            if fire > now, fire <= limit, seen.insert(idPrefix + event.id).inserted {
                out.append(CallReminder(id: idPrefix + event.id, title: event.title,
                                        body: "Starts at \(Clock.time(event.start, calendar)) \u{00B7} \(event.calendarName)",
                                        fire: fire, start: event.start, join: join.url, atStart: false))
            }
            if alsoAtStart, event.start > now, event.start <= limit, seen.insert(nowPrefix + event.id).inserted {
                out.append(CallReminder(id: nowPrefix + event.id, title: event.title,
                                        body: "Starts now \u{00B7} \(event.calendarName)",
                                        fire: event.start, start: event.start, join: join.url, atStart: true))
            }
        }
        return out.sorted { ($0.fire, $0.id) < ($1.fire, $1.id) }
    }
}
