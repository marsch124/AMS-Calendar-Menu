import XCTest
@testable import CalendarMenuCore

/// Join links, the rules of the "Change event" page and the key's label. Every name, link and time is invented.
final class EventsTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }

    private func at(_ day: Int, _ month: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    func testJoinFindsAVideoCallInLinkPlaceOrNotes() {
        XCTAssertEqual(Join.link(url: "https://zoom.us/j/5550001111", place: nil, notes: nil)?.service, "Zoom")
        XCTAssertEqual(Join.link(url: nil, place: "https://meet.google.com/abc-defg-hij", notes: nil)?.service, "Meet")
        let teams = Join.link(url: nil, place: "Room 2", notes: "Agenda below.\nJoin: <https://teams.microsoft.com/l/meetup-join/19%3ainvented>.")
        XCTAssertEqual(teams?.service, "Teams")
        XCTAssertEqual(teams?.url.absoluteString, "https://teams.microsoft.com/l/meetup-join/19%3ainvented")
        XCTAssertEqual(Join.link(url: nil, place: nil, notes: "Sub-domain: https://acme.zoom.us/j/1, thanks.")?.url.absoluteString, "https://acme.zoom.us/j/1")
    }

    func testJoinIgnoresOrdinaryLinksAndLookalikes() {
        XCTAssertNil(Join.link(url: "https://example.com/menu", place: "Garden Street 4", notes: "See https://notzoom.us/j/1"))
        XCTAssertNil(Join.link(url: nil, place: nil, notes: nil))
    }

    func testChangeNeedsANameAndAnEndAfterTheStart() {
        var edit = EventEdit(title: "Dentist", start: at(30, 11, 14, 30), end: at(30, 11, 15, 30))
        XCTAssertNil(edit.problem(calendar: calendar))
        edit.title = "  "
        XCTAssertEqual(edit.problem(calendar: calendar), "Give the event a name.")
        edit.title = "Dentist"
        edit.end = at(30, 11, 14, 30)
        XCTAssertEqual(edit.problem(calendar: calendar), "It ends before it starts.")
    }

    func testMovingTheStartKeepsTheLength() {
        var edit = EventEdit(title: "Padel", start: at(30, 11, 17), end: at(30, 11, 18, 30))
        edit.moveStart(to: at(1, 12, 9))
        XCTAssertEqual(edit.end, at(1, 12, 10, 30))
    }

    func testAllDayRunsFromTheFirstSecondToTheLast() {
        var edit = EventEdit(title: "Trip", start: at(4, 12, 13), end: at(6, 12, 8), allDay: true)
        let times = edit.times(calendar: calendar)
        XCTAssertEqual(times.start, at(4, 12, 0))
        XCTAssertEqual(times.end, at(7, 12, 0).addingTimeInterval(-1))
        // One day: the same day in both fields is fine.
        edit.end = edit.start
        XCTAssertNil(edit.problem(calendar: calendar))
        // Switching "All day" off gives it an hour at 09:00.
        edit.setAllDay(false, calendar: calendar)
        XCTAssertEqual(edit.start, at(4, 12, 9))
        XCTAssertEqual(edit.end, at(4, 12, 10))
    }

    func testKeyLabelAndUsable() {
        XCTAssertEqual(KeyCombo.standard.label, "\u{2303}\u{2325}C")
        XCTAssertEqual(KeyCombo(keyCode: 49, key: "Space", shift: true, command: true).label, "\u{21E7}\u{2318}Space")
        XCTAssertTrue(KeyCombo.standard.isUsable)
        XCTAssertFalse(KeyCombo(keyCode: 8, key: "C", shift: true).isUsable)
    }
}

/// The reminder before a call: which events, when it goes off. Every name and link is invented.
final class RemindersTests: XCTestCase {
    func testOnlyCallsThatStartLaterGetAReminderTenMinutesBefore() {
        let calendar = Clock.calendar(timeZone: TimeZone(identifier: "Europe/Stockholm")!)
        func at(_ hour: Int, _ minute: Int = 0, day: Int = 30) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
        }
        func event(_ name: String, _ start: Date, link: String? = "https://zoom.us/j/5550001111", allDay: Bool = false) -> DayEvent {
            DayEvent(id: name + "-1", title: name, start: start, end: start.addingTimeInterval(1800), allDay: allDay,
                     calendarName: "Home", link: link)
        }
        let now = at(13, 50)
        let events = [
            event("Later call", at(16)),
            event("No link", at(15), link: nil),
            event("All day call", at(0), allDay: true),
            event("Running call", at(13)),
            event("Inside the window", at(13, 55)),
            event("Exactly ten", at(14)),
            event("Long ago", at(23, 0, day: 1)),
            event("Far away", at(14, 0, day: 2)),
        ]
        let plan = Reminders.plan(events: events, now: now, minutesBefore: 10, alsoAtStart: false, calendar: calendar)
        XCTAssertEqual(plan.map(\.title), ["Later call"])
        XCTAssertEqual(plan.first?.fire, at(15, 50))
        XCTAssertEqual(plan.first?.id, "call-Later call-1")
        XCTAssertEqual(plan.first?.body, "Starts at 16:00 \u{00B7} Home")
        // Five minutes before: the call at 14:00 is just outside the window of 13:55.
        let five = Reminders.plan(events: events, now: now, minutesBefore: 5, alsoAtStart: false, calendar: calendar).map(\.title)
        XCTAssertEqual(five, ["Exactly ten", "Later call"])
        // Starts now (0.7.1): a second item at the start time, own id; also for a call inside the window; none when switched off.
        let both = Reminders.plan(events: events, now: now, minutesBefore: 10, calendar: calendar)
        XCTAssertEqual(both.map(\.id), ["callnow-Inside the window-1", "callnow-Exactly ten-1", "call-Later call-1", "callnow-Later call-1"])
        let starts = both.last
        XCTAssertEqual(starts?.fire, at(16))
        XCTAssertEqual(starts?.body, "Starts now \u{00B7} Home")
        XCTAssertEqual(starts?.atStart, true)
        XCTAssertEqual(Reminders.eventID(of: "callnow-Later call-1"), "Later call-1")
        XCTAssertEqual(Reminders.plan(events: events, now: now, minutesBefore: 10, alsoAtStart: false, calendar: calendar).map(\.id), ["call-Later call-1"])
    }
}
