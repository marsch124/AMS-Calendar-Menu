import AppKit
import EventKit
import CalendarMenuCore

/// The Mac's calendars, through Apple's EventKit. The only file that touches them.
/// It reads events, lists calendars, adds an event, and changes or deletes the one event the person points at.
final class CalendarStore {
    private let store = EKEventStore()
    /// Called on the main thread whenever anything in the calendars changed.
    var onChange: (() -> Void)?
    private var watcher: NSObjectProtocol?

    init() {
        watcher = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in
            self?.onChange?()
        }
    }

    deinit {
        if let watcher { NotificationCenter.default.removeObserver(watcher) }
    }

    var access: AppModel.Access {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: return .allowed
        case .notDetermined: return .notAsked
        default: return .refused
        }
    }

    /// Puts the Mac's own question on the screen (only the first time; afterwards it just answers).
    func ask(_ done: @escaping () -> Void) {
        store.requestFullAccessToEvents { _, _ in
            DispatchQueue.main.async { done() }
        }
    }

    /// Every event calendar, by account and then by name.
    func calendars() -> [CalendarInfo] {
        store.calendars(for: .event)
            .map { CalendarInfo(id: $0.calendarIdentifier, name: $0.title, account: $0.source?.title ?? "On My Mac",
                                colorHex: $0.color.hexString, canAdd: $0.allowsContentModifications) }
            .sorted { ($0.account.lowercased(), $0.name.lowercased()) < ($1.account.lowercased(), $1.name.lowercased()) }
    }

    /// The calendar the Mac itself puts new events into.
    var defaultCalendarID: String? { store.defaultCalendarForNewEvents?.calendarIdentifier }

    /// The events of a stretch of days, without the calendars switched off in Settings.
    func events(in interval: DateInterval, hidden: Set<String>) -> [DayEvent] {
        let shown = store.calendars(for: .event).filter { !hidden.contains($0.calendarIdentifier) }
        guard !shown.isEmpty, interval.duration > 0 else { return [] }
        let predicate = store.predicateForEvents(withStart: interval.start, end: interval.end, calendars: shown)
        return store.events(matching: predicate).map { event in
            DayEvent(id: (event.eventIdentifier ?? UUID().uuidString) + "-" + String(Int(event.startDate.timeIntervalSince1970)),
                     title: (event.title?.isEmpty == false ? event.title : nil) ?? "No name",
                     start: event.startDate, end: event.endDate, allDay: event.isAllDay,
                     calendarID: event.calendar.calendarIdentifier, calendarName: event.calendar.title,
                     colorHex: event.calendar.color.hexString,
                     place: event.location?.isEmpty == false ? event.location : nil,
                     notes: event.notes?.isEmpty == false ? event.notes : nil,
                     link: event.url?.absoluteString,
                     sourceID: event.eventIdentifier,
                     repeats: event.hasRecurrenceRules || event.isDetached,
                     canChange: event.calendar.allowsContentModifications && (!event.hasAttendees || event.organizer?.isCurrentUser == true))
        }
    }

    /// The Mac's own copy of one shown event — for one that repeats, the very day that was clicked.
    private func find(_ shown: DayEvent) -> EKEvent? {
        guard let sourceID = shown.sourceID, let calendar = store.calendar(withIdentifier: shown.calendarID) else { return nil }
        let predicate = store.predicateForEvents(withStart: shown.start.addingTimeInterval(-1), end: shown.end.addingTimeInterval(1), calendars: [calendar])
        return store.events(matching: predicate).first { $0.eventIdentifier == sourceID && abs($0.startDate.timeIntervalSince(shown.start)) < 1 }
    }

    private func gone() -> NSError {
        NSError(domain: "AMSCalendarMenu", code: 2, userInfo: [NSLocalizedDescriptionKey: "That event is not in the calendar any more."])
    }

    /// Saves a changed event. `later` = for one that repeats: this one and all later ones.
    func change(_ shown: DayEvent, to edit: EventEdit, later: Bool, calendar: Calendar) throws {
        guard let event = find(shown) else { throw gone() }
        let times = edit.times(calendar: calendar)
        event.title = edit.title.trimmingCharacters(in: .whitespacesAndNewlines)
        event.isAllDay = edit.allDay
        event.startDate = times.start
        event.endDate = times.end
        event.location = edit.place.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : edit.place
        event.notes = edit.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : edit.notes
        if edit.calendarID != shown.calendarID, let target = store.calendar(withIdentifier: edit.calendarID) { event.calendar = target }
        try store.save(event, span: later ? .futureEvents : .thisEvent, commit: true)
    }

    /// Deletes an event for good. `later` = for one that repeats: this one and all later ones.
    func delete(_ shown: DayEvent, later: Bool) throws {
        guard let event = find(shown) else { throw gone() }
        try store.remove(event, span: later ? .futureEvents : .thisEvent, commit: true)
    }

    /// Saves a new event from the "New event from mail" page. A video call link in the place also goes into the link field.
    func add(_ edit: EventEdit, calendar: Calendar) throws {
        guard let target = store.calendar(withIdentifier: edit.calendarID) else {
            throw NSError(domain: "AMSCalendarMenu", code: 1, userInfo: [NSLocalizedDescriptionKey: "That calendar is not on this Mac any more."])
        }
        let times = edit.times(calendar: calendar)
        let event = EKEvent(eventStore: store)
        event.title = edit.title.trimmingCharacters(in: .whitespacesAndNewlines)
        event.calendar = target
        event.isAllDay = edit.allDay
        event.startDate = times.start
        event.endDate = times.end
        let place = edit.place.trimmingCharacters(in: .whitespacesAndNewlines)
        event.location = place.isEmpty ? nil : place
        event.notes = edit.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : edit.notes
        if let join = Join.link(url: nil, place: place, notes: nil) { event.url = join.url }
        try store.save(event, span: .thisEvent, commit: true)
    }

    /// Saves one new event. Throws with the Mac's own words when the calendar refuses it.
    func add(_ parsed: ParsedLine, calendarID: String) throws {
        guard let calendar = store.calendar(withIdentifier: calendarID) else {
            throw NSError(domain: "AMSCalendarMenu", code: 1, userInfo: [NSLocalizedDescriptionKey: "That calendar is not on this Mac any more."])
        }
        let event = EKEvent(eventStore: store)
        event.title = parsed.title
        event.calendar = calendar
        event.isAllDay = parsed.allDay
        event.startDate = parsed.start
        // An all-day event of one day ends on the same day for Apple's calendars.
        event.endDate = parsed.allDay ? parsed.end.addingTimeInterval(-1) : parsed.end
        try store.save(event, span: .thisEvent, commit: true)
    }
}
