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
