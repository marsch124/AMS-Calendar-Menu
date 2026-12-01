# AMS Calendar Menu

A small Mac menu bar app. It shows a small calendar with three dots and today's date and, beside it, in two small lines, the time to your next event. A click opens a panel with an add line, the month and the lists of today and tomorrow.

It keeps no data of its own: events stay in the calendars already on the Mac (the same ones Fantastical and Apple's Calendar show). Version 0.4 (5).

## Folders
- `Core` holds the rules (bar text, month, lists, add line, Swedish red days) and their tests.
- `App` holds the screens, the settings window and the guide.
- `Docs` holds the written specification (`SPEC.md`) and the TestFlight notes.
- `Tools` holds helper scripts.

## Working on it
- Run the tests: `swift test --package-path Core`
- Make the Xcode project: `xcodegen generate`
- Delivered through TestFlight; bundle id `com.schabbauer.AMSCalendarMenu`.

## Rule
No real data ever goes in this repository. Every example (Dentist, Lunch, calendar "Home") is invented.
