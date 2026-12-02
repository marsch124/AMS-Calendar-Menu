import AppKit
import Combine
import ServiceManagement
import CalendarMenuCore

/// Everything the screens show, and the few things they can do. The rules themselves live in CalendarMenuCore.
final class AppModel: ObservableObject {
    enum Access { case notAsked, allowed, refused }

    /// "0.1 (1)"
    static let version: String = {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "0.1"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }()

    @Published private(set) var access: Access = .notAsked
    @Published private(set) var calendars: [CalendarInfo] = []
    @Published private(set) var usualCalendarID: String?
    @Published private(set) var openAtLogin = false
    /// The events of the shown month, of today and tomorrow, and of a picked day and the day after.
    @Published private(set) var events: [DayEvent] = []
    @Published private(set) var now: Date
    /// The first day of the month the panel shows.
    @Published private(set) var shownMonth: Date
    /// The day picked in the month; nil = today.
    @Published private(set) var pickedDay: Date?
    /// The row whose details are open.
    @Published var openEventID: String?
    @Published var addText = "" { didSet { if addText != oldValue { addedNote = nil; addProblem = nil } } }
    /// The calendar for this one event; nil = the usual one.
    @Published var addCalendarID: String?
    /// "Added: Lunch · Fri 4 Dec · 12:00" after a save.
    @Published private(set) var addedNote: String?
    @Published private(set) var addProblem: String?
    /// The "Change event" page while it is open, and the event it changes.
    @Published var edit: EventEdit?
    @Published private(set) var editEvent: DayEvent?
    /// True while the page is "New event from mail" (nothing in the calendar yet) rather than "Change event".
    @Published private(set) var editIsNew = false
    /// Under the title of "New event from mail": what the time was read from, or that none was found.
    @Published private(set) var mailNote: String?
    @Published private(set) var mailNoteIsWarning = false
    /// True while the "New event" page was filled from text marked in another app (PopClip), not from a mail.
    @Published private(set) var newFromText = false
    /// For an event that repeats: this one and all later ones.
    @Published var editLater = false
    @Published private(set) var editProblem: String?
    /// The row that is asking "Delete …?".
    @Published var deleteAskID: String?
    /// Goes up each time the panel opens, so the add line takes the keyboard again.
    @Published private(set) var opened = 0
    /// The keys that open the panel from anywhere; nil = no key.
    @Published private(set) var panelKey: KeyCombo?
    /// True when the Mac refused the keys.
    @Published private(set) var panelKeyRefused = false
    /// What the key does; set by the menu bar item.
    var onPanelKey: (() -> Void)?

    let calendar = Clock.calendar()
    /// True in pictures and screen tests: invented events, a fixed clock, nothing read from or written to the Mac.
    let sample: Bool
    private let store: CalendarStore?
    private var hidden: Set<String>
    private var minuteTimer: Timer?
    private var watchers: [NSObjectProtocol] = []
    private let defaults = UserDefaults.standard
    private static let hiddenKey = "hiddenCalendarIDs", usualKey = "usualCalendarID", panelKeyKey = "panelKey"
    private static let remindOnKey = "remindBeforeCalls", remindMinutesKey = "remindMinutesBefore", remindAtStartKey = "remindAtStart"
    /// The reminders before video calls; set by the app. Nil in pictures and screen tests.
    var reminderCenter: ReminderCenter?
    /// "Remind me before calls" (on at first) and how many minutes before (10 at first), as saved.
    @Published private(set) var remindOn = true
    @Published private(set) var remindMinutes = Reminders.standardMinutes
    /// "Also when it starts" (on at first): a second notification at the start time.
    @Published private(set) var remindAtStart = true

    init(sample: Bool = false) {
        self.sample = sample
        let start = sample ? Sample.now : Date()
        now = start
        shownMonth = MonthGrid.firstDay(of: start, calendar: calendar)
        hidden = Set(defaults.stringArray(forKey: Self.hiddenKey) ?? [])
        if sample {
            store = nil
            hidden = []
            access = .allowed
            calendars = Sample.calendars
            usualCalendarID = Sample.calendars.first?.id
            events = Sample.events
            panelKey = .standard
            return
        }
        let store = CalendarStore()
        self.store = store
        remindOn = defaults.object(forKey: Self.remindOnKey) as? Bool ?? true
        remindAtStart = defaults.object(forKey: Self.remindAtStartKey) as? Bool ?? true
        let savedMinutes = defaults.integer(forKey: Self.remindMinutesKey)
        remindMinutes = Reminders.choices.contains(savedMinutes) ? savedMinutes : Reminders.standardMinutes
        if let data = defaults.data(forKey: Self.panelKeyKey) {
            // Saved empty = "No key".
            panelKey = try? JSONDecoder().decode(KeyCombo.self, from: data)
        } else {
            panelKey = .standard
        }
        registerPanelKey()
        store.onChange = { [weak self] in self?.refresh() }
        openAtLogin = SMAppService.mainApp.status == .enabled
        refresh()
        scheduleMinuteTimer()
        let center = NotificationCenter.default
        watchers.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.tick()
            self?.syncReminders()
            self?.scheduleMinuteTimer()
        })
        watchers.append(center.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in self?.tick() })
        watchers.append(center.addObserver(forName: NSNotification.Name.NSSystemClockDidChange, object: nil, queue: .main) { [weak self] _ in
            self?.tick()
            self?.scheduleMinuteTimer()
        })
    }

    // MARK: Reading

    /// Reads access, calendars and events again.
    func refresh() {
        guard let store else { return }
        access = store.access
        guard access == .allowed else { calendars = []; events = []; syncReminders(); return }
        calendars = store.calendars()
        let saved = defaults.string(forKey: Self.usualKey)
        let addable = addableCalendars
        if let saved, addable.contains(where: { $0.id == saved }) {
            usualCalendarID = saved
        } else if let fallback = store.defaultCalendarID, addable.contains(where: { $0.id == fallback }) {
            usualCalendarID = fallback
        } else {
            usualCalendarID = addable.first?.id
        }
        var found: [String: DayEvent] = [:]
        for interval in neededStretches() {
            for event in store.events(in: interval, hidden: hidden) { found[event.id] = event }
        }
        events = found.values.sorted { ($0.start, $0.title) < ($1.start, $1.title) }
        syncReminders()
    }

    /// Puts the reminders for the next day on the Mac (or takes them all away when the setting is off or the
    /// calendars are not allowed). Read on its own, so a month the panel is showing does not matter.
    func syncReminders() {
        guard let store, let center = reminderCenter else { return }
        guard remindOn, access == .allowed else { center.sync([]); return }
        let from = Date()
        let span = DateInterval(start: from, duration: Reminders.horizon + 3600)
        let plan = Reminders.plan(events: store.events(in: span, hidden: hidden), now: from, minutesBefore: remindMinutes, alsoAtStart: remindAtStart, calendar: calendar)
        center.sync(plan)
    }

    /// Settings › Reminders › Save.
    func setReminders(on: Bool, minutes: Int, atStart: Bool = true) {
        remindOn = on
        remindAtStart = atStart
        defaults.set(atStart, forKey: Self.remindAtStartKey)
        remindMinutes = Reminders.choices.contains(minutes) ? minutes : Reminders.standardMinutes
        defaults.set(remindOn, forKey: Self.remindOnKey)
        defaults.set(remindMinutes, forKey: Self.remindMinutesKey)
        syncReminders()
    }

    /// A click on "Show" in a reminder: today's list with that event's details open.
    func showEvent(_ id: String) {
        pickedDay = nil
        shownMonth = MonthGrid.firstDay(of: now, calendar: calendar)
        refresh()
        openEventID = id
    }

    private func neededStretches() -> [DateInterval] {
        var stretches = [MonthGrid.span(month: shownMonth, calendar: calendar)]
        for day in [now, pickedDay].compactMap({ $0 }) {
            let start = calendar.startOfDay(for: day)
            if let end = calendar.date(byAdding: .day, value: 2, to: start) { stretches.append(DateInterval(start: start, end: end)) }
        }
        return stretches
    }

    /// Once a minute, on the minute: the countdown moves on; at midnight the day changes.
    private func tick() {
        let before = now
        now = Date()
        if !calendar.isDate(before, inSameDayAs: now) {
            // A new day: a month left on "this month" follows, and the lists show the new today.
            pickedDay = nil
            if calendar.isDate(shownMonth, equalTo: before, toGranularity: .month) {
                shownMonth = MonthGrid.firstDay(of: now, calendar: calendar)
            }
            refresh()
        }
    }

    private func scheduleMinuteTimer() {
        minuteTimer?.invalidate()
        let next = calendar.nextDate(after: Date(), matching: DateComponents(second: 0), matchingPolicy: .nextTime) ?? Date().addingTimeInterval(60)
        let timer = Timer(fire: next, interval: 60, repeats: true) { [weak self] _ in self?.tick() }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer
    }

    // MARK: What the screens show

    var barText: String { BarText.text(events: events, now: now, calendar: calendar) }
    /// The small calendar's top bar: no colour until the calendars may be read, red while something is still
    /// planned today, the mosaic when nothing more is.
    var barTop: BarArt.Top {
        guard access == .allowed else { return .plain }
        return BarText.nothingMoreToday(events: events, now: now, calendar: calendar) ? .free : .planned
    }
    var barHover: String {
        access == .allowed ? BarText.hover(events: events, now: now, calendar: calendar) : "AMS Calendar Menu may not read your calendars yet"
    }
    var dayNumber: Int { calendar.component(.day, from: now) }
    var monthTitle: String { Clock.monthTitle(shownMonth, calendar) }
    var weeks: [MonthWeek] { MonthGrid.weeks(month: shownMonth, today: now, calendar: calendar) }
    var sections: [DaySection] { DayList.sections(from: pickedDay ?? now, events: events, now: now, calendar: calendar) }
    func dots(on day: Date) -> [String] { DayList.dots(on: day, events: events, calendar: calendar) }
    func isPicked(_ day: MonthDay) -> Bool { pickedDay.map { calendar.isDate($0, inSameDayAs: day.date) } ?? false }
    /// True while the panel shows this month and today's list — then "Today" has nothing to do.
    var isAtToday: Bool { pickedDay == nil && calendar.isDate(shownMonth, equalTo: now, toGranularity: .month) }

    func stepMonth(by months: Int) {
        shownMonth = MonthGrid.step(shownMonth, by: months, calendar: calendar)
        refresh()
    }

    func goToday() {
        pickedDay = nil
        openEventID = nil
        shownMonth = MonthGrid.firstDay(of: now, calendar: calendar)
        refresh()
    }

    func pick(_ day: MonthDay) {
        openEventID = nil
        pickedDay = day.isToday ? nil : day.date
        if !day.inMonth { shownMonth = MonthGrid.firstDay(of: day.date, calendar: calendar) }
        refresh()
    }

    // MARK: Adding

    var addableCalendars: [CalendarInfo] { calendars.filter(\.canAdd) }
    var parsed: ParsedLine? { AddLine.parse(addText, now: now, calendar: calendar) }
    var addCalendar: CalendarInfo? {
        let id = addCalendarID ?? usualCalendarID
        return addableCalendars.first { $0.id == id } ?? addableCalendars.first
    }
    /// What will be saved, without the calendar: "Lunch · Fri 4 Dec · 12:00–13:00"
    var previewText: String? {
        guard let parsed else { return nil }
        let whole = AddLine.preview(parsed, calendarName: "", calendar: calendar)
        return whole.components(separatedBy: " \u{00B7} in ").first
    }

    func add() {
        guard let parsed else {
            addProblem = addText.trimmingCharacters(in: .whitespaces).isEmpty ? "Type a name first, for example: Lunch Fri 12" : "That line has a day and a time but no name yet."
            return
        }
        guard let target = addCalendar else { addProblem = "There is no calendar on this Mac that takes new events."; return }
        do {
            if !sample { try store?.add(parsed, calendarID: target.id) }
            let when = parsed.allDay ? Clock.dayLong(parsed.start, calendar) : Clock.dayLong(parsed.start, calendar) + " \u{00B7} " + Clock.time(parsed.start, calendar)
            addText = ""
            addCalendarID = nil
            addedNote = "Added: \(parsed.title) \u{00B7} \(when)"
            refresh()
        } catch {
            addProblem = "Not saved: " + error.localizedDescription
        }
    }

    // MARK: Changing and deleting

    func isAddable(_ calendarID: String) -> Bool { addableCalendars.contains { $0.id == calendarID } }

    func startChange(_ event: DayEvent) {
        guard event.canChange else { return }
        deleteAskID = nil
        editProblem = nil
        editLater = false
        editEvent = event
        edit = EventEdit(from: event)
    }

    func cancelChange() {
        edit = nil
        editEvent = nil
        editProblem = nil
        editIsNew = false
        newFromText = false
        mailNote = nil
        mailNoteIsWarning = false
    }

    // MARK: A mail dropped on the menu bar item

    /// Fills the "New event from mail" page from a dropped mail. Nothing is saved until Save.
    func startFromMail(_ mail: Mail) {
        let target = addCalendar?.id ?? ""
        let proposal = MailEvent.proposal(from: mail, now: sample ? Sample.now : Date(), calendar: calendar, calendarID: target)
        deleteAskID = nil
        openEventID = nil
        editProblem = nil
        editLater = false
        editEvent = nil
        editIsNew = true
        newFromText = false
        edit = proposal.edit
        if proposal.timeFound, let words = proposal.readFrom {
            mailNote = "Read from the mail: \u{201C}\(words)\u{201D}" + (proposal.join.map { " \u{00B7} \($0.service) link found" } ?? "")
            mailNoteIsWarning = false
        } else {
            mailNote = "No time found in the mail \u{2014} set Starts." + (proposal.join.map { " \($0.service) link found." } ?? "")
            mailNoteIsWarning = true
        }
    }

    // MARK: Text marked in another app (PopClip, Alfred, a Shortcut)

    /// Fills the "New event from text" page from text marked in another app. Nothing is saved until Save.
    func startFromText(_ text: String) {
        let target = addCalendar?.id ?? ""
        let proposal = MarkedText.proposal(from: text, now: sample ? Sample.now : Date(), calendar: calendar, calendarID: target)
        deleteAskID = nil
        openEventID = nil
        editProblem = nil
        editLater = false
        editEvent = nil
        editIsNew = true
        newFromText = true
        edit = proposal.edit
        if proposal.timeFound, let words = proposal.readFrom {
            mailNote = "Read from the text: \u{201C}\(words)\u{201D}" + (proposal.join.map { " \u{00B7} \($0.service) link found" } ?? "")
            mailNoteIsWarning = false
        } else {
            mailNote = "No time found in the text \u{2014} set Starts." + (proposal.join.map { " \($0.service) link found." } ?? "")
            mailNoteIsWarning = true
        }
    }

    /// A drop that held no mail and no text.
    func mailNotRead() {
        cancelChange()
        addedNote = nil
        addProblem = "That could not be read. Drag the mail itself from the mail list, or select its text and drag that."
    }

    func saveChange() {
        guard let edit else { return }
        if let problem = edit.problem(calendar: calendar) { editProblem = problem; return }
        if editIsNew { saveNew(edit); return }
        guard let event = editEvent else { return }
        do {
            if sample {
                let times = edit.times(calendar: calendar)
                if let index = events.firstIndex(where: { $0.id == event.id }) {
                    events[index].title = edit.title
                    events[index].start = times.start
                    events[index].end = times.end
                    events[index].allDay = edit.allDay
                    events[index].place = edit.place.isEmpty ? nil : edit.place
                    events[index].notes = edit.notes.isEmpty ? nil : edit.notes
                }
            } else {
                try store?.change(event, to: edit, later: editLater && event.repeats, calendar: calendar)
            }
            let times = edit.times(calendar: calendar)
            let when = edit.allDay ? Clock.dayLong(times.start, calendar) : Clock.dayLong(times.start, calendar) + " \u{00B7} " + Clock.time(times.start, calendar)
            cancelChange()
            openEventID = nil
            addedNote = "Changed: \(edit.title.trimmingCharacters(in: .whitespacesAndNewlines)) \u{00B7} \(when)"
            refresh()
        } catch {
            editProblem = "Not saved: " + error.localizedDescription
        }
    }

    private func saveNew(_ edit: EventEdit) {
        do {
            if sample {
                let times = edit.times(calendar: calendar)
                events.append(DayEvent(id: UUID().uuidString, title: edit.title, start: times.start, end: times.end, allDay: edit.allDay,
                                       calendarID: edit.calendarID, calendarName: calendars.first { $0.id == edit.calendarID }?.name ?? "",
                                       colorHex: calendars.first { $0.id == edit.calendarID }?.colorHex ?? "#2E62C4",
                                       place: edit.place.isEmpty ? nil : edit.place, notes: edit.notes.isEmpty ? nil : edit.notes,
                                       link: nil, sourceID: nil, repeats: false, canChange: true))
            } else {
                try store?.add(edit, calendar: calendar)
            }
            let times = edit.times(calendar: calendar)
            let when = edit.allDay ? Clock.dayLong(times.start, calendar) : Clock.dayLong(times.start, calendar) + " \u{00B7} " + Clock.time(times.start, calendar)
            cancelChange()
            addProblem = nil
            addedNote = "Added: \(edit.title.trimmingCharacters(in: .whitespacesAndNewlines)) \u{00B7} \(when)"
            refresh()
        } catch {
            editProblem = "Not saved: " + error.localizedDescription
        }
    }

    func delete(_ event: DayEvent, later: Bool) {
        do {
            if sample { events.removeAll { $0.id == event.id } } else { try store?.delete(event, later: later && event.repeats) }
            deleteAskID = nil
            openEventID = nil
            addProblem = nil
            addedNote = "Deleted: \(event.title)"
            refresh()
        } catch {
            deleteAskID = nil
            addedNote = nil
            addProblem = "Not deleted: " + error.localizedDescription
        }
    }

    /// Opens an event's video call.
    func join(_ event: DayEvent) {
        guard let link = Join.link(event), !sample else { return }
        NSWorkspace.shared.open(link.url)
    }

    // MARK: The panel opens

    /// Called each time the panel opens: a clean start, the keyboard in the add line.
    func panelOpened() {
        cancelChange()
        deleteAskID = nil
        // Every opening starts at today: a day picked earlier is forgotten, and the clock is read afresh
        // (after a night asleep the minute timer may not have told us the day changed).
        now = Date()
        pickedDay = nil
        shownMonth = MonthGrid.firstDay(of: now, calendar: calendar)
        refresh()
        opened += 1
    }

    // MARK: The key that opens the panel

    func setPanelKey(_ combo: KeyCombo?) {
        let before = panelKey
        panelKey = combo
        registerPanelKey()
        if panelKeyRefused, combo != nil {
            // The Mac did not take the new keys: the old ones stay.
            panelKey = before
            registerPanelKey()
            panelKeyRefused = true
            return
        }
        defaults.set(combo.flatMap { try? JSONEncoder().encode($0) } ?? Data(), forKey: Self.panelKeyKey)
    }

    /// While new keys are being pressed in Settings, the old ones stand down.
    func pausePanelKey(_ pause: Bool) {
        guard !sample else { return }
        if pause { HotKey.shared.set(nil) {} } else { registerPanelKey() }
    }

    private func registerPanelKey() {
        guard !sample else { return }
        panelKeyRefused = !HotKey.shared.set(panelKey) { [weak self] in self?.onPanelKey?() }
    }

    // MARK: Settings

    func isShown(_ calendarID: String) -> Bool { !hidden.contains(calendarID) }

    func setShown(_ calendarID: String, _ shown: Bool) {
        objectWillChange.send()
        if shown { hidden.remove(calendarID) } else { hidden.insert(calendarID) }
        defaults.set(Array(hidden).sorted(), forKey: Self.hiddenKey)
        refresh()
    }

    func setUsual(_ calendarID: String) {
        guard addableCalendars.contains(where: { $0.id == calendarID }) else { return }
        usualCalendarID = calendarID
        defaults.set(calendarID, forKey: Self.usualKey)
    }

    func setOpenAtLogin(_ on: Bool) {
        guard !sample else { openAtLogin = on; return }
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("AMS Calendar Menu: open at login could not be changed: \(error.localizedDescription)")
        }
        openAtLogin = SMAppService.mainApp.status == .enabled
    }

    func askForAccess() {
        guard let store else { return }
        if store.access == .refused { openPrivacySettings(); return }
        store.ask { [weak self] in self?.refresh() }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") { NSWorkspace.shared.open(url) }
    }

    /// Opens Fantastical on a day; Apple's Calendar when Fantastical is not on this Mac.
    func showInCalendarApp(_ day: Date) {
        let stamp = Clock.formatter("yyyy-MM-dd", calendar).string(from: day)
        if let url = URL(string: "x-fantastical://date/\(stamp)"), NSWorkspace.shared.urlForApplication(toOpen: url) != nil {
            NSWorkspace.shared.open(url)
        } else {
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
        }
    }

    var hasFantastical: Bool {
        URL(string: "x-fantastical://date/2026-01-01").map { NSWorkspace.shared.urlForApplication(toOpen: $0) != nil } ?? false
    }

    /// The button that shows an event's day in the calendar app: "Fantastical", or "Calendar" when Fantastical is not on this Mac.
    var calendarAppButton: String { sample || hasFantastical ? "Fantastical" : "Calendar" }

    func quit() { NSApp.terminate(nil) }

    // MARK: For pictures

    /// The sample panel as it looks before the Mac has allowed the calendars.
    func pretendNoAccess() { access = .notAsked }
    /// For pictures (`--free`): a day with nothing more planned, so the menu bar item shows its mosaic top bar.
    func pretendFreeDay() { events.removeAll { !$0.allDay && calendar.isDate($0.start, inSameDayAs: now) } }

    /// Puts the sample panel into a state worth a picture.
    func stage(addText: String? = nil, openEvent: String? = nil, changeEvent: String? = nil, deleteEvent: String? = nil) {
        if let addText { self.addText = addText }
        if let openEvent { openEventID = events.first { $0.title == openEvent }?.id }
        if let changeEvent, let event = events.first(where: { $0.title == changeEvent }) { startChange(event) }
        if let deleteEvent, let event = events.first(where: { $0.title == deleteEvent }) { openEventID = event.id; deleteAskID = event.id }
    }
}

/// Invented calendars and events for pictures and screen tests. "Now" is Monday 30 Nov 2026, 13:50.
enum Sample {
    static let calendar = Clock.calendar()
    static func at(_ day: Int, _ month: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)) ?? Date()
    }
    static let now = at(30, 11, 13, 50)

    static let calendars = [
        CalendarInfo(id: "home", name: "Home", account: "iCloud", colorHex: "#2F6FDE", canAdd: true),
        CalendarInfo(id: "health", name: "Health", account: "iCloud", colorHex: "#D97706", canAdd: true),
        CalendarInfo(id: "sport", name: "Sport", account: "iCloud", colorHex: "#7C3AED", canAdd: true),
        CalendarInfo(id: "car", name: "Car and house", account: "iCloud", colorHex: "#1F8F3A", canAdd: true),
        CalendarInfo(id: "birthdays", name: "Birthdays", account: "Other", colorHex: "#8E8E93", canAdd: false),
    ]

    private static func event(_ title: String, _ start: Date, minutes: Int = 60, _ cal: Int, place: String? = nil, notes: String? = nil, allDay: Bool = false, link: String? = nil) -> DayEvent {
        let c = calendars[cal]
        return DayEvent(id: title + String(Int(start.timeIntervalSince1970)), title: title, start: start, end: start.addingTimeInterval(Double(minutes) * 60),
                        allDay: allDay, calendarID: c.id, calendarName: c.name, colorHex: c.colorHex, place: place, notes: notes, link: link)
    }

    static let events: [DayEvent] = [
        event("Call the bank", at(30, 11, 9), minutes: 30, 0),
        event("Dentist", at(30, 11, 14, 30), 1, place: "Tooth House, Garden Street 4", notes: "Yearly check. Bring the card."),
        event("Call with Petra", at(30, 11, 16), minutes: 30, 0, link: "https://zoom.us/j/5550001111"),
        event("Padel with Jonas", at(30, 11, 17, 30), minutes: 90, 2, place: "Court 3"),
        event("Dinner at Elsa's", at(30, 11, 19, 30), minutes: 150, 0),
        event("Car service", at(1, 12, 8), 3),
        event("Hairdresser", at(1, 12, 11), minutes: 45, 1),
        event("Book club", at(2, 11, 18), 0), event("Run with Mia", at(5, 11, 7), 2), event("Plumber", at(9, 11, 10), 0),
        event("Eye test", at(9, 11, 15), 1), event("Tyres", at(12, 11, 8), 3), event("Massage", at(17, 11, 16), 1),
        event("Concert", at(20, 11, 19), minutes: 120, 0), event("Swim", at(24, 11, 7), 2), event("Chimney sweep", at(24, 11, 13), 3),
        event("Vaccination", at(27, 11, 9), minutes: 20, 1), event("Lunch with Karin", at(4, 12, 12), 0),
    ]
}
