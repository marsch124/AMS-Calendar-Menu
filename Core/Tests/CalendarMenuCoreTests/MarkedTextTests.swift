import XCTest
@testable import CalendarMenuCore

/// Reading text marked in another app into an event. Every name, link and time is invented.
final class MarkedTextTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }

    private func at(_ day: Int, _ month: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    func testMarkedTextBecomesAnEvent() {
        let now = at(30, 11, 13, 50)   // a Monday

        // The link PopClip opens.
        let url = URL(string: "amscalendarmenu://new?text=Lunch%20with%20Karin%20Fri%2012%3A30")!
        XCTAssertEqual(MarkedText.text(from: url), "Lunch with Karin Fri 12:30")
        XCTAssertNil(MarkedText.text(from: URL(string: "amscalendarmenu://new?text=%20")!))
        XCTAssertNil(MarkedText.text(from: URL(string: "https://example.com/new?text=Lunch")!))

        // One short line is read like the add line.
        let line = MarkedText.proposal(from: "Lunch with Karin Fri 12:30", now: now, calendar: calendar, calendarID: "home")
        XCTAssertEqual(line.edit.title, "Lunch with Karin")
        XCTAssertEqual(line.edit.start, at(4, 12, 12, 30))
        XCTAssertEqual(line.edit.end, at(4, 12, 13, 30))
        XCTAssertEqual(line.edit.calendarID, "home")
        XCTAssertEqual(line.edit.notes, "")
        XCTAssertTrue(line.timeFound)
        XCTAssertEqual(line.readFrom, "Fri 12:30")

        // Several lines are read like a mail: first line = name, the time and the call link come from the text,
        // and the whole text is kept in the notes.
        let text = "Pottery evening class\nWe start at 1pm ET today.\nJoin here: https://us02web.zoom.us/j/12345678901?pwd=example"
        let long = MarkedText.proposal(from: text, now: now, calendar: calendar)
        XCTAssertEqual(long.edit.title, "Pottery evening class")
        XCTAssertEqual(long.edit.start, at(30, 11, 19))
        XCTAssertTrue(long.timeFound)
        XCTAssertEqual(long.join?.service, "Zoom")
        XCTAssertEqual(long.edit.place, "https://us02web.zoom.us/j/12345678901?pwd=example")
        XCTAssertEqual(long.edit.notes, text)

        // No day and no time: the name is kept, the start is a guess to be checked.
        let bare = MarkedText.proposal(from: "Call the plumber", now: now, calendar: calendar)
        XCTAssertEqual(bare.edit.title, "Call the plumber")
        XCTAssertFalse(bare.timeFound)
        XCTAssertEqual(bare.edit.start, at(30, 11, 14))
        XCTAssertEqual(bare.edit.notes, "")
    }
}
