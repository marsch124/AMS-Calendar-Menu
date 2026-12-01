import XCTest
@testable import CalendarMenuCore

/// The menu bar text, the month and the day lists. Every name and time is invented.
final class RulesTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }

    private func at(_ day: Int, _ month: Int, _ hour: Int, _ minute: Int, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func event(_ title: String, _ start: Date, minutes: Int = 60, allDay: Bool = false, colour: String = "#2F6FDE") -> DayEvent {
        DayEvent(id: title, title: title, start: start, end: start.addingTimeInterval(Double(minutes) * 60), allDay: allDay, colorHex: colour)
    }

    // MARK: The menu bar

    func testBarCountsDownInTheLastHour() {
        let events = [event("Dentist", at(30, 11, 14, 30)), event("Padel with Jonas", at(30, 11, 17, 0))]
        XCTAssertEqual(BarText.text(events: events, now: at(30, 11, 13, 50), calendar: calendar), "40 min")
        XCTAssertEqual(BarText.text(events: events, now: at(30, 11, 13, 30), calendar: calendar), "60 min")
        XCTAssertEqual(BarText.hover(events: events, now: at(30, 11, 13, 50), calendar: calendar), "Dentist \u{00B7} 14:30 \u{00B7} in 40 min")
    }

    func testBarShowsTheStartTimeEarlier() {
        let events = [event("Dentist", at(30, 11, 14, 30))]
        XCTAssertEqual(BarText.text(events: events, now: at(30, 11, 13, 29), calendar: calendar), "14:30")
        XCTAssertEqual(BarText.hover(events: events, now: at(30, 11, 9, 0), calendar: calendar), "Dentist \u{00B7} 14:30")
    }

    func testNoMoreEventsToday() {
        let allDay = event("Birthday Anna", at(30, 11, 0, 0), minutes: 24 * 60, allDay: true)
        let running = event("Dentist", at(30, 11, 14, 30))
        let tomorrow = event("Car service", at(1, 12, 8, 0))
        // Nothing more with a time today: no text beside the small calendar, and the mosaic top bar.
        XCTAssertEqual(BarText.text(events: [allDay, running, tomorrow], now: at(30, 11, 14, 45), calendar: calendar), "")
        XCTAssertTrue(BarText.nothingMoreToday(events: [allDay, running, tomorrow], now: at(30, 11, 14, 45), calendar: calendar))
        XCTAssertFalse(BarText.nothingMoreToday(events: [running], now: at(30, 11, 9, 0), calendar: calendar))
        XCTAssertEqual(BarText.hover(events: [allDay], now: at(30, 11, 9, 0), calendar: calendar), "Nothing more today")
    }

    func testBarLooksPastARunningEventToTheNextStart() {
        let events = [event("Dentist", at(30, 11, 14, 30)), event("Padel with Jonas", at(30, 11, 17, 0))]
        XCTAssertEqual(BarText.text(events: events, now: at(30, 11, 14, 45), calendar: calendar), "17:00")
        XCTAssertEqual(BarText.minutes(to: events[1], now: at(30, 11, 16, 59)), 1)
    }

    // MARK: The month

    func testNovember2026HasSixWeeksFrom44To49() {
        let weeks = MonthGrid.weeks(month: at(15, 11, 12, 0), today: at(30, 11, 13, 50), calendar: calendar)
        XCTAssertEqual(weeks.map(\.number), [44, 45, 46, 47, 48, 49])
        XCTAssertEqual(weeks.first?.days.first?.number, 26)
        XCTAssertEqual(weeks.first?.days.first?.inMonth, false)
        XCTAssertEqual(weeks.last?.days.last?.number, 6)
        XCTAssertEqual(weeks.last?.days.first?.isToday, true)
        XCTAssertEqual(weeks.flatMap(\.days).filter(\.isToday).count, 1)
    }

    func testSundaysAndRedDaysAreRed() {
        let weeks = MonthGrid.weeks(month: at(15, 11, 12, 0), today: at(30, 11, 13, 50), calendar: calendar)
        let firstWeek = weeks[0].days
        XCTAssertEqual(firstWeek[5].holiday, "Alla helgons dag")   // Sat 31 Oct 2026
        XCTAssertTrue(firstWeek[5].isRed)
        XCTAssertTrue(firstWeek[6].isRed)                           // Sun 1 Nov
        XCTAssertFalse(firstWeek[4].isRed)                          // Fri 30 Oct
        let december = MonthGrid.weeks(month: at(1, 12, 12, 0), today: at(30, 11, 13, 50), calendar: calendar)
        let christmas = december.flatMap(\.days).first { $0.number == 25 && $0.inMonth }
        XCTAssertEqual(christmas?.holiday, "Juldagen")
        XCTAssertEqual(december.last?.number, 53)                   // 28 Dec 2026 – 3 Jan 2027
    }

    func testMonthStepAndSpan() {
        let december = MonthGrid.step(at(30, 11, 13, 50), by: 1, calendar: calendar)
        XCTAssertEqual(Clock.monthTitle(december, calendar), "December 2026")
        XCTAssertEqual(Clock.monthTitle(MonthGrid.step(at(30, 11, 13, 50), by: 2, calendar: calendar), calendar), "January 2027")
        let span = MonthGrid.span(month: at(30, 11, 13, 50), calendar: calendar)
        XCTAssertEqual(span.start, at(26, 10, 0, 0))
        XCTAssertEqual(span.end, at(7, 12, 0, 0))
    }

    // MARK: The lists

    func testSectionsAreTodayAndTomorrowWithAllDayFirst() {
        let now = at(30, 11, 13, 50)
        let events = [
            event("Padel with Jonas", at(30, 11, 17, 0)),
            event("Call the bank", at(30, 11, 9, 0)),
            event("Birthday Anna", at(30, 11, 0, 0), minutes: 24 * 60 - 1, allDay: true),
            event("Car service", at(1, 12, 8, 0)),
            event("Hairdresser", at(2, 12, 11, 0)),
        ]
        let sections = DayList.sections(from: now, events: events, now: now, calendar: calendar)
        XCTAssertEqual(sections.map(\.title), ["Today \u{00B7} Mon 30 Nov", "Tomorrow \u{00B7} Tue 1 Dec"])
        XCTAssertEqual(sections[0].rows.map(\.title), ["Birthday Anna", "Call the bank", "Padel with Jonas"])
        XCTAssertEqual(sections[1].rows.map(\.title), ["Car service"])
        XCTAssertTrue(DayList.isOver(events[1], now: now))
        XCTAssertFalse(DayList.isOver(events[0], now: now))
    }

    func testAPickedRedDayNamesItsHoliday() {
        let now = at(30, 11, 13, 50)
        let sections = DayList.sections(from: at(25, 12, 0, 0), events: [], now: now, calendar: calendar)
        XCTAssertEqual(sections.map(\.title), ["Fri 25 Dec \u{00B7} Juldagen", "Sat 26 Dec \u{00B7} Annandag jul"])
        XCTAssertEqual(sections.map(\.kind), [.other, .other])
    }

    func testTimeLabelsCountdownAndDots() {
        let now = at(30, 11, 13, 50)
        let dentist = event("Dentist", at(30, 11, 14, 30), colour: "#D97706")
        let padel = event("Padel with Jonas", at(30, 11, 17, 0), colour: "#7C3AED")
        let dinner = event("Dinner at Elsa's", at(30, 11, 19, 30), colour: "#D97706")
        let birthday = event("Birthday Anna", at(30, 11, 0, 0), minutes: 24 * 60 - 1, allDay: true, colour: "#1F8F3A")
        let late = event("Night train", at(29, 11, 22, 0), minutes: 240)
        let all = [dentist, padel, dinner, birthday, late]
        XCTAssertEqual(DayList.timeLabel(dentist, on: now, calendar: calendar), "14:30")
        XCTAssertEqual(DayList.timeLabel(birthday, on: now, calendar: calendar), "all day")
        XCTAssertEqual(DayList.timeLabel(late, on: now, calendar: calendar), "until 02:00")
        XCTAssertEqual(DayList.countdown(dentist, events: all, now: now, calendar: calendar), "in 40 min")
        XCTAssertNil(DayList.countdown(padel, events: all, now: now, calendar: calendar))
        XCTAssertEqual(DayList.dots(on: now, events: all, calendar: calendar), ["#1F8F3A", "#2F6FDE", "#D97706"])
        XCTAssertEqual(DayList.detailTime(dentist, calendar: calendar), "Mon 30 Nov \u{00B7} 14:30\u{2013}15:30")
        XCTAssertEqual(DayList.detailTime(birthday, calendar: calendar), "Mon 30 Nov \u{00B7} all day")
    }

    func testTheBarTextInTwoLines() {
        let cases: [(String, String, String)] = [
            ("14:30", "14:", "30"), ("09:05", "09:", "05"), ("40 min", "40", "min"), ("1 min", "1", "min"),
            ("Mon 30", "Mon", "30"), ("Today", "Today", ""), ("", "", "")
        ]
        for (text, top, bottom) in cases {
            let lines = BarText.lines(text)
            XCTAssertEqual(lines.top, top, text)
            XCTAssertEqual(lines.bottom, bottom, text)
        }
    }

    func testAPlaceInSight() {
        XCTAssertFalse(BarPlace.needsRepair(saved: BarPlace.home, visible: false, unseenSeconds: 60))
        XCTAssertFalse(BarPlace.needsRepair(saved: 8250, visible: true, unseenSeconds: 60))
        XCTAssertFalse(BarPlace.needsRepair(saved: 8250, visible: false, unseenSeconds: 5))
        XCTAssertTrue(BarPlace.needsRepair(saved: 8250, visible: false, unseenSeconds: 10))
        // A full bar: the text fits only when the leftmost icon can move that far and stay clear of the notch.
        // The two small lines are 16 points wide (0.3's one big line was 53), so they fit where the big line did not.
        XCTAssertFalse(BarPlace.hasRoom(leftmost: 791, limit: 751, extra: 53))
        XCTAssertTrue(BarPlace.hasRoom(leftmost: 791, limit: 751, extra: 16))
        XCTAssertTrue(BarPlace.hasRoom(leftmost: 833, limit: 751, extra: 53))
        XCTAssertTrue(BarPlace.hasRoom(leftmost: 791, limit: 751, extra: 0))
        // An item that is not in the bar yet counts its whole width: the small calendar (27) and the text (16).
        XCTAssertFalse(BarPlace.hasRoom(leftmost: 791, limit: 751, extra: 27 + 16))
    }
}
