# AMS Calendar Menu

A small Mac menu bar app. It shows a small calendar with three dots and one number. Its top bar is red when something is still planned today, and the number is then the time your next event starts (in its last hour: the minutes left); when nothing more is planned the top bar is a mosaic of colours and the number is today's date. Nothing stands beside it. A click opens a panel with an add line, the month and the lists of today and tomorrow.

It keeps no data of its own: events stay in the calendars already on the Mac (the same ones Fantastical and Apple's Calendar show). Version 0.10.1 (15).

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
