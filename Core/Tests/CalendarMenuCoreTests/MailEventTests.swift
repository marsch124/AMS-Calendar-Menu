import XCTest
@testable import CalendarMenuCore

/// Reading a dropped mail into an event. Every name, link and time is invented.
final class MailEventTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .iso8601)
        c.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return c
    }

    private func at(_ day: Int, _ month: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
    }

    private var now: Date { at(1, 12, 17, 20) }

    private func b64url(_ s: String) -> String {
        Data(s.utf8).base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    private func eml(subject: String, text: String, html: String? = nil) -> String {
        var s = "From: =?UTF-8?Q?Acme_Studio?= <hello@example.com>\nSubject: \(subject)\nDate: Tue, 1 Dec 2026 12:01:00 -0500\nMIME-Version: 1.0\n"
        if let html {
            s += "Content-Type: multipart/alternative; boundary=\"XYZ\"\n\n--XYZ\nContent-Type: text/plain; charset=utf-8\nContent-Transfer-Encoding: quoted-printable\n\n\(text)\n--XYZ\nContent-Type: text/html; charset=utf-8\n\n\(html)\n--XYZ--\n"
        } else {
            s += "Content-Type: text/plain; charset=utf-8\n\n\(text)\n"
        }
        return s
    }

    func testWholeMailWithTrackingLinkGivesTheEvent() {
        let zoom = "https://us02web.zoom.us/j/123456789?pwd=abc"
        let html = "<p>Join at 1pm ET <a href=\"https://example.click.kit-mail3.com/abc/def/\(b64url(zoom))\">Join class</a></p>"
        let raw = eml(subject: "=?UTF-8?Q?Fusion_Live_Class_Starts_in_1_Hour_=E2=8F=B0?=",
                      text: "Your class is at 1pm ET today.=\n", html: html)
        let p = MailEvent.proposal(from: MailFile.parse(raw), now: now, calendar: calendar)
        XCTAssertEqual(p.edit.title, "Fusion Live Class")
        XCTAssertEqual(p.edit.start, at(1, 12, 19))
        XCTAssertEqual(p.edit.end, at(1, 12, 20))
        XCTAssertEqual(p.join?.service, "Zoom")
        XCTAssertEqual(p.join?.url.absoluteString, zoom)
        XCTAssertEqual(p.edit.place, zoom)
        XCTAssertTrue(p.timeFound)
        XCTAssertTrue(p.edit.notes.hasPrefix("From the mail of Acme Studio: Fusion Live Class"))
        XCTAssertTrue(p.edit.notes.contains(zoom))
    }

    func testPlainSubjectAndUrlParameterTrackingLink() {
        let zoom = "https://acme.zoom.us/j/555"
        let enc = zoom.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        let raw = eml(subject: "Fusion Live Class Starts in 1 Hour ⏰", text: "Class 1pm ET\nhttps://t.example.net/r?url=\(enc)&x=1")
        let mail = MailFile.parse(raw)
        XCTAssertEqual(mail.subject, "Fusion Live Class Starts in 1 Hour ⏰")
        let p = MailEvent.proposal(from: mail, now: now, calendar: calendar)
        XCTAssertEqual(p.edit.title, "Fusion Live Class")
        XCTAssertEqual(p.join?.url.absoluteString, zoom)
    }

    func testRangeGivesTheEnd() {
        let p = MailEvent.proposal(from: Mail(subject: "Workshop", sender: "Acme", sent: at(1, 12, 18), body: "Today 1-2:30pm ET, see you."), now: now, calendar: calendar)
        XCTAssertEqual(p.edit.start, at(1, 12, 19))
        XCTAssertEqual(p.edit.end, at(1, 12, 20, 30))
    }

    func testOnlyStartsInAnHourIsSentPlusOneHourRoundedToFiveMinutes() {
        let sent = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 18, minute: 1))!
        let p = MailEvent.proposal(from: Mail(subject: "Live class starts in 1 hour", sender: "Acme", sent: sent, body: "Get ready."), now: now, calendar: calendar)
        XCTAssertTrue(p.timeFound)
        XCTAssertEqual(p.edit.start, at(1, 12, 19))
        XCTAssertEqual(p.edit.end, at(1, 12, 20))
    }

    func testNoTimeAtAllGuessesTheNextFullHour() {
        let p = MailEvent.proposal(from: Mail(subject: "Hello", sender: "Acme", body: "Nice to meet you."), now: now, calendar: calendar)
        XCTAssertFalse(p.timeFound)
        XCTAssertEqual(p.edit.start, at(1, 12, 18))
        XCTAssertEqual(p.edit.end, at(1, 12, 19))
        XCTAssertNil(p.readFrom)
    }

    func testDraggedTextWithoutHeadersIsTheBody() {
        let mail = MailFile.parse("Call with Sam at 3pm CET\nhttps://meet.google.com/abc-defg-hij")
        XCTAssertEqual(mail.subject, "")
        XCTAssertTrue(mail.body.hasPrefix("Call with Sam"))
        let p = MailEvent.proposal(from: mail, now: now, calendar: calendar)
        XCTAssertEqual(p.edit.start, at(1, 12, 15))
        XCTAssertEqual(p.join?.service, "Meet")
        XCTAssertEqual(p.edit.title, "Event from mail")
    }

    func testCleanTitle() {
        XCTAssertEqual(MailEvent.cleanTitle("Re: Fwd: Team call 🎉"), "Team call")
        XCTAssertEqual(MailEvent.cleanTitle("Yoga Starts in 30 minutes"), "Yoga")
    }

    func testWrittenDateSetsTheDayAcrossZones() {
        let p = MailEvent.proposal(from: Mail(subject: "Webinar", sender: "Acme", sent: at(1, 12, 18), body: "Thursday, December 3 at 7:30 AM PST"), now: now, calendar: calendar)
        XCTAssertTrue(p.timeFound)
        // 07:30 in Los Angeles on 3 Dec = 16:30 in Stockholm on 3 Dec.
        XCTAssertEqual(p.edit.start, at(3, 12, 16, 30))
    }
}

final class MailEventDayTests: XCTestCase {
    func testEveningPacificTimeKeepsItsWrittenDay() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        let sent = cal.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 10))!
        let mail = Mail(subject: "Workshop", sent: sent, body: "Thursday, December 3 at 7:30 PM PST")
        let p = MailEvent.proposal(from: mail, now: sent, calendar: cal)
        // 19:30 in California on 3 Dec = 04:30 on 4 Dec in Sweden.
        XCTAssertEqual(cal.dateComponents([.month, .day, .hour, .minute], from: p.edit.start), DateComponents(month: 12, day: 4, hour: 4, minute: 30))
    }
}
