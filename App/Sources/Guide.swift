import Foundation

/// One part of "How it works": a picture and a few one-sentence lines.
struct GuidePart: Identifiable {
    let id: String
    let title: String
    /// Base name of the picture; the files are "<name>-day.png" and "<name>-night.png".
    let picture: String?
    let lines: [String]
}

struct Release: Identifiable {
    let id = UUID()
    let version: String
    let date: String
    let items: [String]
}

enum SignKind {
    case barCalendar, barCountdown, barTime, barDate
    case todayCircle, pickedRing, redNumber, greyNumber, dots, weekNumber
    case colourBar, paleRow, inMinutes, greenLine
    case headingToday, headingTomorrow, buttonFull
}

struct GuideSign: Identifiable {
    let id = UUID()
    let kind: SignKind
    let name: String
    let meaning: String
}

enum Guide {
    static let parts: [GuidePart] = [
        GuidePart(id: "bar", title: "The menu bar", picture: "guide-bar", lines: [
            "A small calendar shows today's date number.",
            "Beside it stands \"40 min\" in the last hour before your next event.",
            "Earlier, it shows the start time, for example \"14:30\".",
            "When nothing more is planned today, it shows today's date.",
            "When the menu bar is too full for the text, only the small calendar shows.",
            "Point at it to see the name, for example \"Dentist · 14:30 · in 40 min\".",
            "Right-click it for Settings and Quit."
        ]),
        GuidePart(id: "panel", title: "The panel", picture: "guide-panel", lines: [
            "1 Type a line and press Add to put a new event in your calendar.",
            "2 The month: use < and > to move, and Today to come back.",
            "3 The pale blue column at the left is the week number.",
            "4 The list of today, with the time in front of each name.",
            "5 The list of tomorrow, below it.",
            "6 Settings are at the bottom left, the version at the bottom right."
        ]),
        GuidePart(id: "add", title: "Adding an event", picture: "guide-add", lines: [
            "Type one line, for example \"Lunch Fri 12\".",
            "Swedish words work too, for example \"Tandläkare tors 14:30\".",
            "The green line shows what will be saved before you save it.",
            "No time makes an all-day event; a time alone lasts one hour.",
            "No day means today.",
            "Press Return or Add; the small calendar name changes the calendar for this one event."
        ]),
        GuidePart(id: "details", title: "An event's details", picture: "guide-details", lines: [
            "Click a row to open its details right there.",
            "You see the day and time, the calendar, the place and the first lines of the notes.",
            "\"Show day in Fantastical\" opens Fantastical on that day.",
            "Changing or deleting an event is done in Fantastical.",
            "Click the row again to close the details."
        ]),
        GuidePart(id: "settings", title: "Settings", picture: "guide-settings", lines: [
            "Tick the calendars you want to see; unticked ones are hidden everywhere.",
            "\"New events go into\" is the calendar that Add uses.",
            "\"Open at login\" starts the app when your Mac starts.",
            "Done closes the window; so does Escape."
        ]),
        GuidePart(id: "limits", title: "Good to know", picture: nil, lines: [
            "The app shows what the calendars on your Mac hold, nothing more.",
            "A calendar that lives only in Fantastical is not seen.",
            "It cannot change or delete events.",
            "It has no alerts of its own; your calendar's alerts keep working.",
            "The Fantastical button needs Fantastical to be installed."
        ])
    ]

    static let signs: [GuideSign] = [
        GuideSign(kind: .barCalendar, name: "Small calendar in the menu bar", meaning: "The app, with today's date number. Alone, without a text: the menu bar is too full for the text"),
        GuideSign(kind: .barCountdown, name: "Minutes in the menu bar, e.g. \"40 min\"", meaning: "Time until the next event, in its last hour"),
        GuideSign(kind: .barTime, name: "A time in the menu bar, e.g. \"14:30\"", meaning: "When the next event starts"),
        GuideSign(kind: .barDate, name: "A date in the menu bar, e.g. \"Mon 30\"", meaning: "Nothing more is planned today"),
        GuideSign(kind: .todayCircle, name: "Filled blue circle", meaning: "Today"),
        GuideSign(kind: .pickedRing, name: "Blue ring", meaning: "The day you picked"),
        GuideSign(kind: .redNumber, name: "Red number", meaning: "A Sunday or a Swedish public holiday"),
        GuideSign(kind: .greyNumber, name: "Grey number", meaning: "A day of the month before or after"),
        GuideSign(kind: .dots, name: "Up to three small dots", meaning: "Events that day, in their calendar's colours"),
        GuideSign(kind: .weekNumber, name: "Number on pale blue", meaning: "The week number"),
        GuideSign(kind: .colourBar, name: "Thin coloured bar", meaning: "The calendar the event belongs to"),
        GuideSign(kind: .paleRow, name: "Pale row", meaning: "The event is over"),
        GuideSign(kind: .inMinutes, name: "Orange \"in 40 min\"", meaning: "The next event, in its last hour"),
        GuideSign(kind: .greenLine, name: "Green line", meaning: "What will be saved, or what was just added"),
        GuideSign(kind: .headingToday, name: "Orange heading", meaning: "The list of today"),
        GuideSign(kind: .headingTomorrow, name: "Purple heading", meaning: "The list of tomorrow or of another day"),
        GuideSign(kind: .buttonFull, name: "Button in full colour", meaning: "The main button of the screen")
    ]

    static let whatsNew: [Release] = [
        Release(version: "0.1.1", date: "30 Nov 2026", items: [
            "Changed: the app icon now has three small dots in its top bar, on purpose not in a line and not the same size; before, the top bar of the little calendar was empty, and now three dots sit between the two rings and the top bar is a little taller.",
            "Nothing else changed: the menu bar item, the panel, Settings and all marks and colours are the same as in 0.1."
        ]),
        Release(version: "0.1", date: "30 Nov 2026", items: [
            "New: a small Mac app that lives in the menu bar and has no Dock icon.",
            "New: it shows the events of the calendars already on your Mac, the same ones Fantastical and Apple's Calendar show.",
            "New: the menu bar shows a small calendar with today's date number.",
            "New: beside it, \"40 min\" in the last hour before your next event, the start time before that, and today's date when nothing more is planned.",
            "New: when the menu bar is too full for the text, only the small calendar shows, so the item never slips out of sight behind the notch. The text comes back by itself when there is room again.",
            "New: all-day events and events already running never count for that text.",
            "New: pointing at the item shows the name, for example \"Dentist · 14:30 · in 40 min\".",
            "New: a click opens the panel with the add line, the month, the list of today and the list of tomorrow.",
            "New: type one line such as \"Lunch Fri 12\" or \"Tandläkare tors 14:30\"; English and Swedish day words work, and a green line shows what will be saved.",
            "New: the month starts on Monday, with week numbers, red Sundays and Swedish red days, and up to three dots per day.",
            "New: click a day to see it and the day after; Today brings you back.",
            "New: click a row to see its details, and open that day in Fantastical.",
            "New: Settings with a list of calendars to show, the calendar for new events, and Open at login.",
            "New: right-click the menu bar item for Settings and Quit.",
            "New: this guide, with pictures, and the list of signs."
        ])
    ]
}
