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
    case barCountdown, barTime, barDate, barPlain, barLit
    case todayCircle, pickedRing, redNumber, greyNumber, dots, weekNumber
    case colourBar, paleRow, inMinutes, greenLine, joinPill
    case headingToday, headingTomorrow, dayCard, sandFill, buttonFull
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
            "The small calendar has three dots in its top bar and one number below.",
            "A red top bar means something is still planned today; the number is the time it starts.",
            "\"14\" with a small raised \"30\" means 14:30.",
            "In the last hour it counts down: \"40\" with a small raised \"m\" means 40 minutes.",
            "A top bar in many colours means nothing more is planned today; the number is today's date.",
            "A top bar without colour means the Mac has not allowed the calendars yet.",
            "Point at it to see the name, for example \"Dentist · 14:30 · in 40 min\"; right-click it for Settings and Quit.",
            "Drop a mail on it to make an event from it.",
            "Mark text in any app and press \"Calendar Menu\" in PopClip's bar to make an event from it."
        ]),
        GuidePart(id: "panel", title: "The panel", picture: "guide-panel", lines: [
            "1 Type a line and press Add to put a new event in your calendar.",
            "2 Today always stands on top, on a sunny yellow card, with the time in front of each name.",
            "3 The list of tomorrow, below it, without a card.",
            "4 The month: use < and > to move, and Today to come back.",
            "5 The pale blue column at the left is the week number.",
            "6 The month and the bottom line sit on a soft sand fill; Settings are at the bottom left, the version at the bottom right.",
            "A day you pick in the month gets its own purple card.",
            "Every time the panel opens it starts at today.",
            "Press Control + Option + C in any app to open the panel with the cursor in the add line.",
            "Opening the app again, from Alfred or a key on your Deck Mate, opens the panel too."
        ]),
        GuidePart(id: "add", title: "Adding an event", picture: "guide-add", lines: [
            "Type one line, for example \"Lunch Fri 12\".",
            "Swedish words work too, for example \"Tandläkare tors 14:30\".",
            "The green line shows what will be saved before you save it.",
            "No time makes an all-day event; a time alone lasts one hour.",
            "No day means today.",
            "Press Return or Add; the small calendar name changes the calendar for this one event."
        ]),
        GuidePart(id: "mail", title: "A mail into the calendar", picture: "guide-mail", lines: [
            "Drag a mail from Apple Mail onto the small calendar in the menu bar.",
            "The small calendar lights up while you hold the mail over it; let go.",
            "The panel opens on \"New event from mail\", already filled in: name, start time, place and a note about the mail.",
            "The time is read from the mail and turned into your own time; with no length in the mail, the event lasts one hour.",
            "Check it, then Save; Cancel or Escape throws it away, and the mail stays where it is."
        ]),
        GuidePart(id: "text", title: "Marked text into the calendar", picture: "guide-text", lines: [
            "Mark some text in any app, for example \"Lunch with Karin Fri 12:30\".",
            "Press \"Calendar Menu\" in PopClip's bar, the button with the small calendar and a plus.",
            "The panel opens under the small calendar on \"New event from text\", already filled in: name, start time, place and notes.",
            "A short line is read like the add line; a longer text takes its first line as the name and puts all of it into the notes.",
            "A line under the title says what the time was read from; check it, then Save; Cancel or Escape throws it away."
        ]),
        GuidePart(id: "details", title: "An event's details", picture: "guide-details", lines: [
            "Click a row to open its details right there.",
            "You see the day and time, the calendar, the place and the first lines of the notes.",
            "\"Change\" opens the page to change the event.",
            "\"Delete\" asks first, then deletes the event from your calendar for good.",
            "\"Fantastical\" opens Fantastical on that day.",
            "A video call shows one more line, for example \"Zoom call\".",
            "Click the row again to close the details."
        ]),
        GuidePart(id: "change", title: "Changing an event", picture: "guide-change", lines: [
            "On the page you can change the name, the times, the calendar, the place and the notes.",
            "When you move the start, the end moves along, so the event keeps its length.",
            "Cancel or Escape throws your changes away; Save or Return keeps them.",
            "For an event that repeats, you choose \"Only this one\" or \"This and all later ones\".",
            "Deleting an event that repeats asks the same.",
            "A green line then tells what was changed or deleted.",
            "The change goes into your Mac's calendars, so all your devices see it."
        ]),
        GuidePart(id: "reminders", title: "Reminder before calls", picture: "guide-reminders", lines: [
            "Before an event with a Zoom, Teams or Meet link (10 minutes before, or the minutes you chose), the Mac shows a reminder with the name and the start time.",
            "Press \"Join\" in the reminder to open the call; \"Show\" or a click on the reminder opens the panel at that event.",
            "A second one comes when the call starts: \"Starts now\", with the same Join button.",
            "In Settings you switch it off, choose 5, 10 or 15 minutes, or switch \"Also when it starts\" off, then press Save."
        ]),
        GuidePart(id: "settings", title: "Settings", picture: "guide-settings", lines: [
            "Tick the calendars you want to see; unticked ones are hidden everywhere.",
            "\"New events go into\" is the calendar that Add uses.",
            "\"Open at login\" starts the app when your Mac starts.",
            "\"Key to open the panel\" shows the keys; \"Change…\" lets you press new ones, \"No key\" switches it off.",
            "\"Reminders before calls\" has a switch, the minutes before and \"Also when it starts\"; Save keeps your change, Cancel puts the old one back.",
            "Done closes the window; so does Escape."
        ]),
        GuidePart(id: "limits", title: "Good to know", picture: nil, lines: [
            "The app shows what the calendars on your Mac hold, nothing more.",
            "A calendar that lives only in Fantastical is not seen.",
            "Birthdays, holidays and invitations from other people cannot be changed here.",
            "A small \"Join\" button on a row opens the video call of that event.",
            "Besides the reminder before a call, it has no alerts of its own; your calendar's alerts keep working.",
            "The Fantastical button needs Fantastical to be installed."
        ])
    ]

    static let signs: [GuideSign] = [
        GuideSign(kind: .barTime, name: "Red top bar and a time, e.g. 14 with a small raised 30", meaning: "Something is still planned today; the next event starts at 14:30"),
        GuideSign(kind: .barCountdown, name: "Red top bar and minutes, e.g. 40 with a small raised m", meaning: "The next event starts in 40 minutes; shown in its last hour"),
        GuideSign(kind: .barDate, name: "Mosaic top bar and a plain number", meaning: "Nothing more is planned today; the number is today's date"),
        GuideSign(kind: .barPlain, name: "Small calendar without colour", meaning: "The Mac has not allowed the calendars yet; the number is today's date"),
        GuideSign(kind: .todayCircle, name: "Filled blue circle", meaning: "Today"),
        GuideSign(kind: .pickedRing, name: "Blue ring", meaning: "The day you picked"),
        GuideSign(kind: .redNumber, name: "Red number in the month", meaning: "A Sunday or a Swedish public holiday (not the red top bar of the menu bar)"),
        GuideSign(kind: .greyNumber, name: "Grey number", meaning: "A day of the month before or after"),
        GuideSign(kind: .dots, name: "Up to three small dots", meaning: "Events that day, in their calendar's colours"),
        GuideSign(kind: .weekNumber, name: "Number on pale blue", meaning: "The week number"),
        GuideSign(kind: .colourBar, name: "Thin coloured bar", meaning: "The calendar the event belongs to"),
        GuideSign(kind: .paleRow, name: "Pale row", meaning: "The event is over"),
        GuideSign(kind: .inMinutes, name: "Orange \"in 40 min\"", meaning: "The next event, in its last hour"),
        GuideSign(kind: .greenLine, name: "Green line", meaning: "What will be saved, or what was just added, changed or deleted"),
        GuideSign(kind: .joinPill, name: "Small \"Join\" button on a row or in a reminder", meaning: "The event has a video call link; a click opens the call"),
        GuideSign(kind: .barLit, name: "Small calendar lit up while you hold a mail over it", meaning: "Let go to make an event from the mail"),
        GuideSign(kind: .headingToday, name: "Orange word \"Today\"", meaning: "The list of today"),
        GuideSign(kind: .headingTomorrow, name: "Purple word, e.g. \"Tomorrow\"", meaning: "The list of tomorrow or of another day"),
        GuideSign(kind: .dayCard, name: "Soft card with a thin line", meaning: "The first day of the list: today in sunny yellow, a day you picked in purple"),
        GuideSign(kind: .sandFill, name: "Soft sand fill", meaning: "The month and the bottom line, kept quiet"),
        GuideSign(kind: .buttonFull, name: "Button in full colour", meaning: "The main button of the screen")
    ]

    static let whatsNew: [Release] = [
        Release(version: "0.10.1 (15)", date: "8 Dec 2026", items: [
            "New: How it works starts with a line that opens this app's course - a practice screen in the browser where you try every part without touching your own data.",
            "Unchanged: everything else, including the menu bar item, the panel, Settings, the key and the app icon."
        ]),
        Release(version: "0.10 (14)", date: "8 Dec 2026", items: [
            "Changed: the menu bar item takes less room. Before: while something was still planned today, a text stood beside the small calendar in two small lines (\"18:\" over \"00\", or \"40\" over \"min\"), and the item was 42 to 43 points wide. Now: nothing stands beside the small calendar any more, and the item is always 26 points wide, 16 to 17 points narrower than before with a text.",
            "New: the time of the next event is now inside the small calendar. Before: the number inside was today's date. Now, with a red top bar (something with a time is still planned today), the number is the start time: the hours big and the minutes small and raised, for example \"18\" with a small raised \"00\", or \"14\" with a small raised \"30\" for 14:30. There is no colon.",
            "New: in the last 60 minutes before the event starts, it counts down. Before: \"40\" over \"min\" beside the small calendar. Now: the minutes big and a small raised \"m\" inside it, for example \"40\" with a small raised \"m\". The hover text and the moment it switches from the time to the countdown (60 minutes or fewer) are the same as before.",
            "Changed: today's date is no longer in the menu bar while something is still planned today. Before: the date number was always inside the small calendar. Now: you find it in the panel, at the top of Today's card, beside the word \"Today\".",
            "Unchanged: with a mosaic top bar (nothing more planned today) the number inside is today's date, as before, in the same size and centred. With a top bar without colour (the Mac has not allowed the calendars yet) it is today's date too.",
            "Changed: the number now has two meanings, told apart by the top bar and by its shape. A red top bar and a number with a small raised part is a time or minutes. A mosaic or plain top bar and a plain number is today's date.",
            "Removed: the rule \"the menu bar is too full for the text\". Before: when there was no room, the text was left out and the small calendar stood alone with its red top bar, and for 10 minutes after the Mac hid the item only the small calendar showed. Now: there is no text beside the item, so it never gets wider and the rule is gone. A small calendar with a red top bar now has one meaning only: something is still planned today.",
            "Unchanged: the safety net for a hidden item. If the Mac puts the item in the far-left group and it is out of sight for 10 seconds, the app puts it back to its starting place.",
            "Changed: the guide part \"The menu bar\", the list of signs and the guide's picture show the number inside the small calendar. The sign list has four menu bar signs now, not five.",
            "Unchanged: the words under the pointer (\"Dentist · 14:30 · in 40 min\", \"Dentist · 14:30\", \"Nothing more today\"), click and right-click, the panel, the add box, Change and Delete, the key, dropping a mail, marked text, the reminders before calls, Settings and the app icon."
        ]),
        Release(version: "0.9.2 (13)", date: "2 Dec 2026", items: [
            "Changed: the Tomorrow part of the panel is quieter. Before: the word \"Tomorrow\" was purple and medium-bold, and its event names were white. Now: the word, the date and the event names are grey and in regular weight, so Today stands out.",
            "Unchanged: Today's card, a day you pick in the month, the menu bar, the add box, Change and Delete, the key, mails, marked text and the reminders."
        ]),
        Release(version: "0.9.1 (12)", date: "2 Dec 2026", items: [
            "Fixed: the day number in the small calendar of the menu bar sat too low. Before: it stood in the lower part of the calendar, close to the bottom edge. Now: it is centred in the white area under the top bar, across and up-down, measured by the digits themselves, then a tad higher.",
            "Unchanged: everything else. The text beside the mark, the colours of the top bar, the panel, the add box, Change and Delete, the key, mails, marked text and the reminders."
        ]),
        Release(version: "0.9 (11)", date: "2 Dec 2026", items: [
            "Fixed: the panel could show yesterday on top. Before: a day you had picked in the month stayed picked overnight, so the next morning the card on top said \"Tue 1 Dec\" above \"Today Wed 2 Dec\". After the Mac had slept, the app could also miss that the day had changed. Now: every time the panel opens it starts at today. The clock is read afresh, a picked day is forgotten, and the month goes back to this month.",
            "Fixed: at midnight the app now forgets a picked day too, so the panel never keeps yesterday. Before: a picked day stayed. Now: after midnight it shows today.",
            "Changed: today is always on top, on a sunny yellow card. Before: the card was soft orange. A day you pick in the month still gets a card in its own colour, purple.",
            "Changed: tomorrow has no card any more, and its lines sit closer together. Before: tomorrow stood on a plain list with extra space between the rows. Now: no extra space between the rows.",
            "Changed: the month and the bottom line (Settings…, the key, the version) sit on a soft sand-coloured fill. Before: they stood on the plain panel, as loud as the lists. Now the month is quieter and the lists of the days stand out.",
            "Changed: the guide parts \"The panel\" and the signs list now say sunny yellow for today and show the sand fill.",
            "Unchanged: the menu bar item, the add box, Change and Delete, the key, dropping a mail, marked text, the reminders before calls and Settings."
        ]),
        Release(version: "0.8 (10)", date: "2 Dec 2026", items: [
            "New: mark text in any app and press the new button \"Calendar Menu\" in PopClip's bar (PopClip shows a bar of buttons when you mark text). The button's picture is a small calendar with a plus.",
            "New: the panel opens under the small calendar in the menu bar, on a page \"New event from text\", already filled in. Nothing is saved until you press Save; Cancel or Escape throws it away.",
            "New: a short single line, for example \"Lunch with Karin Fri 12:30\", is read exactly like the add box: the name \"Lunch with Karin\", Friday at 12:30, one hour.",
            "New: a longer text (several lines) takes its first line as the name. The time is looked for anywhere in the text, the same way as in a dropped mail, also with a time zone: \"1pm ET\" becomes your own time.",
            "New: a Zoom, Teams or Meet link in the text becomes the place of the event, so after saving the row shows the small Join button.",
            "New: the whole marked text goes into Notes, so nothing is lost.",
            "New: a line under the title tells what the time was read from, for example: Read from the text: “Fri 12:30”. If no time was found, it says in orange, with the orange exclamation mark, \"No time found in the text — set Starts.\" and the start is the next full hour.",
            "New: the event goes into the same calendar as the add box uses (\"New events go into\" in Settings).",
            "New: other tools can do the same through a link: amscalendarmenu://new?text=<the text>. This works from Alfred, Apple Shortcuts or a key on your Deck Mate.",
            "New: the PopClip button is installed once; yours is already installed.",
            "New: the guide has a part \"Marked text into the calendar\" with a picture, and the part \"The menu bar\" has one more line.",
            "Fixed: a mail that says \"today\" or \"tomorrow\" and is dropped on a later day. Before: the event landed on the day you dropped it. Now: it lands on the day the mail was sent (or the day after, for \"tomorrow\").",
            "Unchanged: the menu bar item, the panel, the add box, Change and Delete, the key, dropping a mail, and the reminders before calls."
        ]),
        Release(version: "0.7.1 (9)", date: "1 Dec 2026", items: [
            "New: a second notification when the call starts. Before: only one reminder, 10 minutes (or the minutes you chose) before the start. Now: that one, and at the start time another one with the name of the event and \"Starts now · Home\" (the calendar it is in).",
            "New: the \"Starts now\" notification has the same two buttons: \"Join\" opens the call, \"Show\" opens the panel at that event.",
            "New: Settings › Reminders before calls has a second switch, \"Also when it starts\", on at first. Before: no such switch. Now: switch it off and only the reminder before the call comes. Like the other settings it waits for Save; Cancel puts the saved one back.",
            "Changed: the main switch \"Remind me before calls\" off still means no reminders at all; \"Also when it starts\" is then greyed out.",
            "Changed: a call that starts in less time than the reminder asks for (for example in 6 minutes with 10 chosen) got no reminder before; now it still gets \"Starts now\" at its start.",
            "Kept: a call that moves, is deleted or loses its link loses both notifications; one event never gets two of the same kind. The guide part \"Reminder before calls\" has one more line and a new picture."
        ]),
        Release(version: "0.7 (8)", date: "1 Dec 2026", items: [
            "New: a reminder before every event that has a video call link (Zoom, Teams, Meet, FaceTime, Webex and the others the small Join button knows). 10 minutes before the start, the Mac shows a notification with the name of the event and \"Starts at 14:30 · Home\" (24-hour clock, and the calendar it is in).",
            "New: the reminder has two buttons. \"Join\" opens the call straight away, in its own app or in the browser. \"Show\" opens the panel with that event's details open. A click on the reminder itself also opens the panel; only the Join button joins.",
            "New: the Mac asks once whether the app may send notifications, the first time there is a call to remind you of. If you say no, nothing else changes.",
            "New: the app plans the reminders for the next 24 hours and plans them again whenever your calendars change, when the app starts and when the Mac wakes up. A call that moves gets its new reminder; a call you delete or take the link out of loses its reminder; one event never gets two.",
            "New: no reminder for all-day events, for events without a video call link, for events in calendars you switched off in Settings, or for a call that starts in less time than the reminder asks for.",
            "New: Settings has a block \"Reminders before calls\" with the switch \"Remind me before calls\" (on at first) and \"Minutes before\": 5, 10 or 15 (10 at first). A change waits for Save; Cancel puts the saved one back.",
            "New: the guide has a part \"Reminder before calls\", the \"Join\" sign also covers the button in the reminder, and the Settings part and \"Good to know\" mention the reminder.",
            "Unchanged: the menu bar item, the panel, adding, changing and deleting events, the key, dropping a mail, and your calendars' own alerts.",
        ]),
        Release(version: "0.6 (7)", date: "1 Dec 2026", items: [
            "New: drag a mail onto the small calendar in the menu bar to make an event from it. This works with a mail dragged out of Apple Mail, and with a piece of text dragged out of any mail.",
            "New: while you hold the mail over the small calendar, it lights up, so you know you can let go.",
            "New: when you let go, the panel opens on a page \"New event from mail\", already filled in. Nothing is saved until you press Save.",
            "New: the name comes from the subject of the mail.",
            "New: the start time is read from the mail, for example \"Fri 5 Dec 14:30\" or \"1pm ET\". If the mail says how long it lasts, that length is used; if not, the event lasts one hour.",
            "New: a time in another time zone is turned into your own time. For example \"1pm ET\" becomes 19:00 for you.",
            "New: the Zoom, Teams or Meet link in the mail becomes the place of the event, so after saving the row shows the small Join button. This also works when the mail hides the link behind a counting link.",
            "New: the page has a note saying which mail the event came from.",
            "New: a line under the title tells what the time was read from, for example \"Read from the mail: 1pm ET\". If no time was found, it says \"No time found in the mail — set Starts.\"",
            "New: Save puts the event in your calendar; Cancel or Escape throws it away. The mail stays where it is in both cases.",
            "Nothing else changed: the add line, the details, Change, Delete, Settings, the key ⌃⌥C and the small calendar's look are the same as in 0.5."
        ]),
        Release(version: "0.5", date: "1 Dec 2026", items: [
            "New: the top bar of the small calendar in the menu bar now has colour. Before, the whole small calendar was plain: black by day and white at night. Now the top bar, the strip with the three dots, is filled with colour, and the three dots in it are white. The rest of the calendar (frame, two rings, date number) and the text beside it stay black by day and white at night.",
            "New: a red top bar means something is still planned today, an event with a time that has not started yet. The red is a coral red taken from your picture. The text beside it is as before: \"40\" over \"min\" in the last hour, the start time earlier, for example \"14:\" over \"30\".",
            "New: a top bar in many colours (a mosaic) means nothing more is planned today. That is a free day, or the evening after the last event. It is four small tiles side by side: orange-red, pink, blue and yellow, taken from your picture.",
            "Changed: on a day with nothing more planned, no text stands beside the small calendar any more. Before, today's date stood beside it in two small lines (\"Mon\" over \"30\"), and the item was 45 points wide. Now the small calendar stands alone and the item is 26 points wide. Today's date is still the number inside the small calendar.",
            "Changed: a small calendar alone now has two meanings, told apart by colour. A mosaic top bar: nothing more is planned today. A red top bar: something is planned, but the menu bar is too full for the text.",
            "Changed: if the Mac has not yet allowed the app to read the calendars, the top bar has no colour: a plain top bar with the thin line under it, as in 0.4.",
            "Changed: the mint tile of your mosaic picture is left out, because you want no teal anywhere. The mosaic has four tiles, not five.",
            "Changed: the item no longer takes its colour from the Mac. Before, the Mac painted it. Now the app draws it and picks black or white itself, following the menu bar's look, by day and by night.",
            "Changed: the guide part \"The menu bar\" and the signs list now tell the three small calendars apart (red top bar, mosaic top bar, no colour). The red top bar is only in the menu bar; a red number in the month is still a Sunday or a Swedish public holiday.",
            "Nothing else changed: the drawing of the small calendar and its three dots, the two small lines and their size, the words under the pointer (\"Nothing more today\" on a free day), click and right-click, the panel, Settings, the key ⌃⌥C and the app icon are the same as in 0.4."
        ]),
        Release(version: "0.4", date: "1 Dec 2026", items: [
            "Changed: the small calendar in the menu bar is now the app's own drawing. Before, it was Apple's plain small calendar with only the date number, and the three small dots you picked for the app icon were not there. Now it shows a page with two rings on top, three small dots in its top bar (not in a line and not the same size, at the same places as in the app icon), a thin line under the top bar, and today's date number below it.",
            "Changed: the text beside the small calendar now stands in two small, thin lines, one over the other: \"18:\" over \"00\", \"40\" over \"min\", \"Mon\" over \"30\". Before, it stood on one line in the menu bar's normal size (13 points). Now each line is 7.5 points and light, with 8.5 points between the lines.",
            "Changed: the size, weight and line spacing are exactly those of the time in AMS Mail Menu, so the two items look like a pair side by side.",
            "Changed: a time is split after its colon; any other text is split at its first space.",
            "Changed: the item is narrower. With \"18:00\" it was 73 points wide; now it is 43 points. The small calendar alone is 27 points, as before. So the text costs 16 points of menu bar, before 46.",
            "Changed: because the text takes less room, it fits far more often in a full menu bar, and the small calendar stays alone less often. The rule is the same: with too little room, only the small calendar shows, and the text comes back by itself.",
            "Changed: the whole item is now one picture, painted by the Mac in the menu bar's own colour, so it is right by day and by night.",
            "Fixed: you asked \"Why do I not see the new icon?\". The three dots had gone only into the app icon, not into the menu bar. Now they are in the menu bar too. The app icon itself is unchanged; it shows one dot for today where the menu bar shows the date number.",
            "Nothing else changed: what the text says and when (minutes in the last hour, the start time earlier, the date on a free day), the words under the pointer, click and right-click, the panel, Settings, the key ⌃⌥C and the app icon are the same as in 0.3."
        ]),
        Release(version: "0.3", date: "1 Dec 2026", items: [
            "New: when the app is already running and you open it again, the panel now opens. This works from Alfred, from Spotlight, from the Finder, from AMS Apps Overview, and from a key on AMS Deck Mate that opens this app. Before, opening the app again did nothing at all.",
            "New: if the panel is already open, opening the app again closes it. It does the same as the keys ⌃⌥C.",
            "Nothing else changed: starting the app fresh, for example when your Mac starts, still does not open the panel. No new screen, no new mark and no new colour."
        ]),
        Release(version: "0.2", date: "30 Nov 2026", items: [
            "New: press Control + Option + C (⌃⌥C) in any app and the panel opens with the cursor already in the add line, so \"Lunch Fri 12\" and Return work without the mouse. Before, the panel opened only with a click on the small calendar in the menu bar.",
            "New: press the same keys again to close the panel; Escape closes it too.",
            "New: the bottom line of the panel now says \"Opens with ⌃⌥C\", between \"Settings…\" and the version.",
            "New: Settings has a block \"Key to open the panel\". It shows the keys. \"Change…\" lets you press new keys, then Cancel or Save (Escape is Cancel). \"No key\" switches the key off.",
            "New: the keys must hold at least one of Control, Option or Command. If the Mac refuses them because they are already taken, a line says \"The Mac did not take these keys. Try others.\" and the old keys stay.",
            "Changed: the open details of an event had one button, \"Show day in Fantastical\", and changing or deleting was only possible in Fantastical. Now there are three buttons side by side, all the same size: \"Change\" in full colour, \"Delete\", and \"Fantastical\".",
            "Changed: the Fantastical button opens Fantastical on that day, as before; it now says only \"Fantastical\", and on a Mac without Fantastical it reads \"Calendar\".",
            "New: \"Change\" turns the panel into a page \"Change event\" with Name, All day, Starts, Ends, Calendar, Place and Notes, and Cancel and Save at the bottom. Escape is Cancel; Return in the name is Save.",
            "New: moving Starts moves Ends along, so the event keeps its length.",
            "New: Save is refused with a short line when the name is empty (\"Give the event a name.\") or when the event ends before it starts (\"It ends before it starts.\").",
            "New: for an event that repeats, the page has one more choice, \"Change\": \"Only this one\" (already chosen) or \"This and all later ones\".",
            "New: \"Delete\" asks first, right in the details: \"Delete \"Dentist\" from your calendar? It cannot be brought back.\" with Cancel and Delete. For an event that repeats there are three buttons, one below the other: \"Only this one\", \"This and all later ones\" and Cancel.",
            "New: after a change or a delete, the green line under the add line says what happened, for example \"Changed: Dentist · Mon 30 Nov · 15:00\" or \"Deleted: Dentist\".",
            "New: changes go into the Mac's calendars and so to all your devices, exactly as if you had made them in Fantastical.",
            "New: events in calendars nobody can write to (birthdays, holidays, subscribed calendars) and invitations sent by someone else have no Change and no Delete. Their details say \"This event cannot be changed here.\" and keep the Fantastical button.",
            "New: an event with a video call link shows a small full-colour \"Join\" button at the right end of its row, in the list of today and tomorrow, until the event is over. One click opens the call, in its own app or in the browser. Before, the link was only visible as text in the notes.",
            "New: the link is found in the event's link field, its place or its notes. Known services: Zoom, Microsoft Teams, Google Meet, FaceTime, Webex, Whereby, GoTo, Jitsi, Skype, Amazon Chime and BlueJeans.",
            "New: the open details show one more line with a small camera, for example \"Zoom call\".",
            "New: the guide has a part \"Changing an event\", and the signs list has the small \"Join\" button; the green line's meaning now also covers changed and deleted.",
            "Changed: the guide part \"Good to know\" no longer says that the app cannot change or delete events.",
            "Changed: the order of the panel. Before: add line, month, today, tomorrow. Now: add line, today, tomorrow, month. So today is the first thing you see.",
            "Changed: today stands on a soft orange card with a thin line round it, and the word \"Today\" is larger and thin, with the date quietly beside it. Before, it was a bold orange heading with no card. A day you pick in the month gets the same card in purple.",
            "Changed: thinner type everywhere in the panel. The month name, the day numbers, the week numbers, \"Today\" and the arrows were bold or semi-bold and are now regular or light.",
            "Changed: thinner lines. The coloured bar in front of each event is 2.5 points wide (before 4), the dots under the days are 3 points (before 4), the ring round a picked day is 1 point (before 1.5), and each week of the month is 26 points tall (before 29).",
            "Changed: \"Settings…\" at the bottom of the panel is now as small as the version beside it.",
            "Changed: the numbers 1 to 6 on the guide's picture of the panel follow the new order.",
            "Nothing else changed: the menu bar item, the add line, the Swedish red days and all colours are the same as in 0.1."
        ]),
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
