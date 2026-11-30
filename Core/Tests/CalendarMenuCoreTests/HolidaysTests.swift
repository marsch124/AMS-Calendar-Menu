import XCTest
@testable import CalendarMenuCore

final class HolidaysTests: XCTestCase {
    func testEasterDates() {
        XCTAssertEqual(SwedishHolidays.easter(year: 2026).month, 4)
        XCTAssertEqual(SwedishHolidays.easter(year: 2026).day, 5)
        XCTAssertEqual(SwedishHolidays.easter(year: 2027).month, 3)
        XCTAssertEqual(SwedishHolidays.easter(year: 2027).day, 28)
        XCTAssertEqual(SwedishHolidays.easter(year: 2025).month, 4)
        XCTAssertEqual(SwedishHolidays.easter(year: 2025).day, 20)
    }

    func testThirteenSortedRedDays() {
        let days = SwedishHolidays.redDays(year: 2026)
        XCTAssertEqual(days.count, 13)
        let keys = days.map { $0.month * 100 + $0.day }
        XCTAssertEqual(keys, keys.sorted())
    }

    func testMovingHolidays() {
        XCTAssertEqual(SwedishHolidays.name(year: 2026, month: 6, day: 20), "Midsommardagen")
        XCTAssertEqual(SwedishHolidays.name(year: 2026, month: 10, day: 31), "Alla helgons dag")
        XCTAssertEqual(SwedishHolidays.name(year: 2026, month: 4, day: 3), "Långfredagen")
        XCTAssertEqual(SwedishHolidays.name(year: 2026, month: 5, day: 14), "Kristi himmelsfärds dag")
    }

    func testNames() {
        XCTAssertEqual(SwedishHolidays.name(year: 2026, month: 12, day: 25), "Juldagen")
        XCTAssertNil(SwedishHolidays.name(year: 2026, month: 12, day: 4))
    }

    func testTwoHolidaysOnOneDate() {
        // Easter 2008 was 23 March, so Ascension fell on 1 May.
        XCTAssertEqual(SwedishHolidays.redDays(year: 2008).count, 13)
        XCTAssertEqual(SwedishHolidays.name(year: 2008, month: 5, day: 1), "Första maj · Kristi himmelsfärds dag")
    }
}
