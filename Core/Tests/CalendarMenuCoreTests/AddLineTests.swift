import XCTest
@testable import CalendarMenuCore

final class AddLineTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }()

    /// Monday 30 Nov 2026, 13:50
    private var now: Date { cal.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 13, minute: 50))! }

    private func at(_ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: m, day: d, hour: h, minute: min))!
    }

    private func parse(_ s: String) -> ParsedLine? { AddLine.parse(s, now: now, calendar: cal) }

    private func check(_ s: String, _ title: String, _ start: Date, _ end: Date, allDay: Bool = false,
                       file: StaticString = #filePath, line: UInt = #line) {
        guard let p = parse(s) else { return XCTFail("nil for \(s)", file: file, line: line) }
        XCTAssertEqual(p, ParsedLine(title: title, start: start, end: end, allDay: allDay), s, file: file, line: line)
    }

    func testWeekdayWithBareHour() { check("Lunch Fri 12", "Lunch", at(12, 4, 12), at(12, 4, 13)) }
    func testSwedishWeekdayTime() { check("Tandläkare tors 14:30", "Tandläkare", at(12, 3, 14, 30), at(12, 3, 15, 30)) }
    func testTomorrowRange() { check("Padel with Jonas tomorrow 17-18.30", "Padel with Jonas", at(12, 1, 17), at(12, 1, 18, 30)) }
    func testSlashDateWithKl() { check("Car service 4/12 kl 8", "Car service", at(12, 4, 8), at(12, 4, 9)) }
    func testAtStaysInTitleWithoutTime() { check("Dinner at Elsa's 19:30", "Dinner at Elsa's", at(11, 30, 19, 30), at(11, 30, 20, 30)) }
    func testBareNumberStaysInTitle() { check("Buy 12 eggs", "Buy 12 eggs", at(11, 30), at(12, 1), allDay: true) }
    func testDateIsAllDay() { check("Birthday Anna 24 Dec", "Birthday Anna", at(12, 24), at(12, 25), allDay: true) }
    func testSwedishTomorrowFirst() { check("imorgon Frisör 11", "Frisör", at(12, 1, 11), at(12, 1, 12)) }
    func testSameWeekdayIsToday() { check("Mon Call the bank 9", "Call the bank", at(11, 30, 9), at(11, 30, 10)) }
    func testNextWeekday() { check("nästa fredag Möte", "Möte", at(12, 11), at(12, 12), allDay: true) }
    func testConnectorsDropped() { check("Dinner on Friday at 5pm", "Dinner", at(12, 4, 17), at(12, 4, 18)) }

    func testNoTitleIsNil() {
        XCTAssertNil(parse(""))
        XCTAssertNil(parse("fri 12"))
    }

    func testPreview() {
        let timed = parse("Lunch Fri 12")!
        XCTAssertEqual(AddLine.preview(timed, calendarName: "Home", calendar: cal), "Lunch · Fri 4 Dec · 12:00–13:00 · in \"Home\"")
        let allDay = parse("Birthday Anna 24 Dec")!
        XCTAssertEqual(AddLine.preview(allDay, calendarName: "Home", calendar: cal), "Birthday Anna · Thu 24 Dec · all day · in \"Home\"")
    }
}
