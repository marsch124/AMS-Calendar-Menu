import AppKit
import EventKit
import CalendarMenuCore

/// The Mac's calendars, through Apple's EventKit. The only file that touches them.
/// It reads events, lists calendars and adds one event; it never changes or deletes anything.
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
                     notes: event.notes?.isEmpty == false ? event.notes : nil)
        }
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
