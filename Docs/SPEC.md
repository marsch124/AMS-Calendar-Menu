# AMS Calendar Menu 0.10 (14): specification

Mac menu bar app. It shows the next event and a small panel with the month and the lists of today and tomorrow. It replaces the menu bar icon of Fantastical for its owner. All example values in this file are invented.

## 1. What it is
- Mac only. Lives in the menu bar. No Dock icon.
- Keeps no data of its own. Events stay in the calendars already on the Mac (the same ones Fantastical and Apple's Calendar show).
- Reads, adds, changes and deletes events through Apple's EventKit with full calendar access.

## 2. The menu bar item
- A small calendar with a coloured top bar and ONE number inside it. Nothing stands beside it (0.10; before: while something was still planned today, a text in two small lines stood beside it).
- The whole item is ONE picture drawn by the app (`BarArt.mark(day:top:inside:dark:)`), no longer a template image the Mac paints. The app picks the ink, black or white, from the menu bar's own look (`button.effectiveAppearance`) and redraws when that changes, so it is right by day and by night.
- The small calendar is the app icon's own drawing, on the 24 grid (one step = 0.92 points, line weight 1.15 points, the picture is 18 points tall): a page with two rings on top, three small dots in its top bar, a line under the top bar at y 11, and one number below it: today's date in 7-point semibold, centred (mosaic or plain top bar), or the time inside (red top bar, see below). The dots, on purpose not in a line and not the same size, sit at (10.0, 8.75, r 0.78), (12.1, 8.2, r 0.85) and (14.05, 8.95, r 0.74), the same places as in the app icon. The app icon itself shows one dot for today where the menu bar shows the date number.
- The top bar (the page above y 10.9 on the 24 grid) is filled with colour (0.5); the three dots in it are white. Frame, rings, line, the number inside are ink (black by day, white at night). The colour state is `BarArt.Top`, three values:
  - `.planned`: RED, coral red #DC6D66. Something is still planned today: an event with a time that has not started yet.
  - `.free`: MOSAIC, four tiles side by side: orange-red #EC713B, pink #E974DB, blue #5D99F2, yellow #F4DA5E. The tiles split at x 8.6, 12.9 and 16.6. Applies when nothing more is planned today (a free day, or the evening after the last event). The mint tile of the owner's picture is left out on purpose (no teal).
  - `.plain`: NO colour, a plain top bar with the thin line under it (as in 0.4). Applies when the Mac has not yet allowed the app to read the calendars.
- The number inside has two meanings, told apart by the top bar's colour and by its shape (0.10): red top bar + a number with a small raised part = a time or minutes; mosaic or plain top bar + a plain number = today's date. The small calendar with a red top bar no longer has the second meaning "the menu bar is too full" (removed in 0.10).
- Red top bar: the number is the start time of the next event, the hours big (6.6-point semibold, narrow digits) and the minutes small (4.4-point semibold, narrow digits) and raised by 1.9 points; no colon; centred across the body under the top bar. 14:30 shows "14" with a small raised "30".
- In the last 60 minutes before the start it counts down: the minutes big and a small raised "m", for example "40" with a small raised "m". Same letters as above.
- Mosaic top bar (nothing more planned today): today's date, 7-point semibold, centred, as before. Top bar without colour (calendars not allowed yet): today's date, as before.
- So today's date is NOT in the menu bar while something is still planned today; it stands in the panel, in the heading of Today's card, beside the word "Today".
- The code: `BarText.inside(_:)` in Core returns (big, small): "14:30" gives ("14","30"), "40 min" gives ("40","m"), "" gives ("",""). It replaces `BarText.lines` (removed in 0.10). Test `testTheTimeInsideTheSmallCalendar` (before: `testTheBarTextInTwoLines`). `BarText.text` still gives "40 min", "14:30" or an empty text (test `testNoMoreEventsToday`). Removed in 0.10: `BarArt.label`, `BarArt.stacked`, `StatusItemController.textFits`, `BarPlace.hasRoom`.
- Width: always 26 points, with or without a time (before 0.10: 42 to 43 points with a text; 0.4: 43 with a text, 27 alone; 0.3: 73 with "18:00"). Nothing costs room in the menu bar any more.
- The next event is the earliest event of today that has a time and starts after now. Ties go to the shorter title in alphabetical order.
- All-day events never count. An event that is already running does not count; the bar looks ahead to the next start. An event of another day never counts.
- Minutes = time to the start, rounded up, never less than 1.
- Text:
  - minutes 60 or fewer: "40 min" (inside the small calendar: "40" with a small raised "m")
  - more than 60 minutes: the start time, for example "14:30" (inside: "14" with a small raised "30")
  - no next event today: no text; the mosaic top bar says it and the number inside is today's date (0.4 and before: the date stood beside the icon)
- Pointing at the item shows: "Dentist · 14:30 · in 40 min" (the "in ..." part only within the last 60 minutes), "Dentist · 14:30" when further away, or "Nothing more today".
- The item is refreshed every minute and whenever the calendars change.
- If the item is out of sight for 10 seconds and its saved place is above 1000 (the far-left group, behind the notch), it is moved back to its starting place (447 from the right end of the screen).

### A full menu bar
- Since 0.10 the item never grows: it is always 26 points wide, so there is nothing to measure. The room check (`BarPlace.hasRoom`, `StatusItemController.textFits`) and the rule "only the small calendar for 10 minutes after the Mac hid it" are removed.
- The item's starting place is 447 points from the right end of the screen. If the Mac ever moves its saved place to the far left group (above 1000) and it is out of sight for 10 seconds, the app puts it back there.

## 3. The panel (left click)
From top to bottom:
1. The add line with a green "Add" button.
2. The list of today, always on top, on a sunny yellow card (0.9; before: soft orange).
3. The list of tomorrow, without a card, rows closer together (0.9).
4. The month with "<", "Today", ">".
5. The week numbers in a pale blue column at the left of the month.
6. The month (4, 5) and the bottom line sit on a soft sand-coloured fill (0.9). The bottom line: "Settings..." at the bottom left, "Opens with ⌃⌥C" in the middle, the version at the bottom right.
- A key press opens the panel from anywhere (see 6a).
- Every time the panel opens it starts at today (0.9): the clock is read afresh, a picked day is forgotten, the month goes back to this month. At midnight a picked day is forgotten too, and a change of day (also after sleep) is noticed. See section 18.
- The look (0.2): today first, thin type, thin lines. Before 0.2 the order was add line, month, today, tomorrow, with bold headings.
- Type: the month name is regular body type; day numbers light (today medium, white on its blue circle); week numbers and weekday heads small and regular; "Today" large and light (title 3); "Tomorrow" medium; times light; names regular; "Settings..." and the version in the small caption size.
- Lines: the coloured bar of a row is 2.5 points wide and 14 tall; the dots under a day are 3 points; the ring round a picked day is 1 point; a week of the month is 26 points tall; the card has corners of 10 points, a fill of its colour at 8 % and a line of half a point at 35 %.

### 3.1 The month
- Monday first. Seven columns headed Mon to Sun. The title reads like "November 2026".
- Every week that has a day of the month in it is shown, Monday to Sunday.
- Week numbers are ISO week numbers, as Swedish calendars print them.
- Today is a filled blue circle.
- Sundays and Swedish red days are red numbers.
- Grey numbers belong to the month before or after.
- Up to three small dots under a day: one per calendar that has an event that day, each in its calendar's colour. All-day events count. An event that spans midnight counts on both days.
- A click on a day shows that day and the day after in the lists; the picked day gets a blue ring. "Today" goes back to today and its month. "<" and ">" move one month.

### 3.2 The lists
- Two lists: the picked day and the day after. By default today and tomorrow.
- The first list stands on a card (sunny yellow for today, purple for a picked day; before 0.9 today was soft orange); the second list (tomorrow) has no card and its rows have no extra space between them (0.9).
- Heading: the first word in the day's colour ("Today" in orange (heading word unchanged in 0.9), "Tomorrow" in purple; for any other day the date itself in purple, for example "Fri 25 Dec"), the rest quietly in grey beside it, for example "Today  Mon 30 Nov" or "Fri 25 Dec  Juldagen". A red day's name is added to the heading. Two holidays on one date are joined with " · ".
- Order: all-day events first, then by start time, then by title. An event shows on every day it touches.
- Row: a thin bar in the calendar's colour, the time, then the name right beside it. An event with a video call link also has a small full-colour "Join" button at the right end of the row until it is over (see 3a).
- Time label: "14:30"; "all day"; "until 02:00" for an event that began the day before and ends on this day; "all day" for one that began earlier and ends later.
- Events that are over (end at or before now) are pale.
- The next event shows an orange "in 40 min" beside its name during its last 60 minutes.
- An empty day says "Nothing planned".

### 3.3 Details
- A click on a row opens its details right there: day and time (for example "Mon 30 Nov · 14:30–15:30" or "Mon 30 Nov · all day"), calendar, place, the first lines of the notes. For an event with a video call link one more line with a small camera: the service's name and "call", for example "Zoom call". A second click closes the details.
- Three buttons side by side, same width and height: "Change" (full colour, the main one), "Delete", and "Fantastical". "Fantastical" opens Fantastical on that day, as before; on a Mac without Fantastical it reads "Calendar" and opens Apple's Calendar.
- Events in calendars nobody can write to (birthdays, holidays, subscribed calendars) and invitations sent by someone else have no "Change" and no "Delete". Their details say "This event cannot be changed here." and keep the Fantastical button.
- After "Delete" is pressed, the details ask first (see 3.4).

### 3.4 Changing and deleting an event
- Change: "Change" turns the panel into a page "Change event" with: Name, All day (switch), Starts, Ends, Calendar, Place, Notes. At the bottom Cancel and Save (full colour). Escape = Cancel. Return in the name = Save.
- Moving Starts moves Ends along by the same amount, so the event keeps its length. With "All day" on, only days are shown; the times are set to the whole day(s). Switching it off gives the event back a start time and one hour.
- Save is refused with a short line, and the page stays open: empty name: "Give the event a name."; ends before it starts: "It ends before it starts."
- For an event that repeats, the page has one more choice "Change": "Only this one" (the default) or "This and all later ones".
- Delete: asks first, right in the details: `Delete "Dentist" from your calendar? It cannot be brought back.` with Cancel and Delete. For an event that repeats there are three buttons, one below the other: "Only this one" (full colour), "This and all later ones" and Cancel.
- The word is "Delete" on purpose: the event is really gone (not "Remove").
- After a change or a delete, the green line under the add line says what happened: "Changed: Dentist · Mon 30 Nov · 15:00" or "Deleted: Dentist".
- Changes are written into the Mac's calendars, and so reach all the devices, exactly as if made in Fantastical.

### 3.5 Join button
- An event that carries a video call link shows a small full-colour "Join" button at the right end of its row, in the lists of the picked day and the day after, until the event is over (end at or before now). One click opens the call, in its own app or the browser.
- The link is searched in the event's link field (URL), then its place, then its notes; the first known one counts.
- Known services: Zoom, Microsoft Teams, Google Meet, FaceTime, Webex, Whereby, GoTo, Jitsi, Skype, Amazon Chime, BlueJeans.
- The open details show the line "<service> call" with a small camera, for example "Zoom call".

## 4. The add line
- Type one line. Day and time words can stand in any order; whatever is left is the title. No title left: nothing is saved.
- Day words, English and Swedish: today/idag, tomorrow/imorgon, weekday names (Mon, Tue ... and mån, tis, ons, tors, fre, lör, sön), the next time that weekday comes round. Connector words (at, on, kl, på, the, den) are ignored.
- Dates: "4 Dec", "Dec 4", "4/12", "2026-12-04", "4." as a day of the month; month names in English and Swedish. The next time that date comes round counts, today included.
- Times: "12", "12:30", "12.30", "kl 8", "3pm", "3 pm", "15h", and ranges "17-18.30", "12-13".
- Defaults: no day = today. No time = an all-day event. A time without an end = 1 hour.
- A green line under the add line shows what will be saved, for example: `Lunch · Fri 4 Dec · 12:00–13:00 · in "Home"`; all-day: `Lunch · Fri 4 Dec · all day · in "Home"`.
- The small calendar name beside the preview is a button that picks another calendar for this one event.
- Return or "Add" saves the event into the usual calendar (or the one picked). The line empties and a green line says "Added: Lunch · Fri 4 Dec · 12:00". The same green line also reports a change or a delete (see 3.4).
- Examples: "Lunch Fri 12", "Tandläkare tors 14:30", "Padel with Jonas tomorrow 17-18.30", "Dinner at Elsa's 4 Dec 19".

## 5. Swedish red days
Thirteen days a year, worked out from rules (no list to keep up to date), names in Swedish:
- Fixed: Nyårsdagen (1 Jan), Trettondedag jul (6 Jan), Första maj (1 May), Sveriges nationaldag (6 Jun), Juldagen (25 Dec), Annandag jul (26 Dec).
- From Easter Sunday (Gregorian, Meeus/Jones/Butcher): Långfredagen (2 days before), Påskdagen (0), Annandag påsk (+1), Kristi himmelsfärds dag (+39), Pingstdagen (+49).
- Midsommardagen: the first Saturday on or after 20 June.
- Alla helgons dag: the first Saturday on or after 31 October.
- Sundays are red as well.

## 6. Right click
Right click (or control-click) on the item: "Settings...", a line, "Quit AMS Calendar Menu".

## 6a. The key to open the panel
- Default keys: Control + Option + C (⌃⌥C), working in any app.
- The key opens the panel with the cursor already in the add line, so "Lunch Fri 12" + Return works without the mouse. Pressing the keys again closes the panel; so does Escape.
- Opening the running app again (Alfred, Spotlight, Finder, AMS Apps Overview, a key on AMS Deck Mate) toggles the panel: closed becomes open, open becomes closed. Same action as the key. A fresh start (for example at login) does not open the panel. Technically this is the app's reopen event (`applicationShouldHandleReopen`), which calls the same toggle as a click on the status item.
- The keys must hold at least one of Control, Option or Command.
- It is a system-wide hotkey of the Mac; it needs no extra permission.
- If the Mac refuses the keys (already taken), a line says "The Mac did not take these keys. Try others." and the old keys stay.
- The chosen keys are kept in the app's own preferences; "No key" switches the hotkey off. The panel's bottom line then shows no "Opens with" text.

## 7. First start and permission
- At first start the Mac asks once whether the app may use the calendars.
- Until then the panel shows one sentence and a full-colour button "Allow calendars".
- If it was refused: a button "Open System Settings" and the words where to switch it on: Privacy & Security › Calendars › AMS Calendar Menu › Full Access.
- The Calendars block in Settings shows the same sentence and button.

## 8. Settings window
About 500 × 600, three tabs ("Settings", "How it works", "What's new") in a segmented picker. Done (full colour) and Escape close it.
- Settings: "Reminders before calls" (0.7, section 16) sits under the key block. "Key to open the panel": shows the keys (for example ⌃⌥C); "Change..." then press the new keys, then Cancel or Save (Escape = Cancel); "No key" switches it off. The refusal line is in 6a. "Calendars", a tick list of all calendars grouped by account, each with its colour dot; unticked = not shown anywhere in the app; all ticked at first. "New events go into", a picker of the calendars that can take events; at first the Mac's own default calendar. "Open at login" switch, off at first. At the bottom: the version, "Quit AMS Calendar Menu", "Done".
- How it works: a guide of seven parts (The menu bar, The panel, Adding an event, An event's details, Changing an event, Settings, Good to know), each with one picture (day and night; Good to know has none) and at most seven one-sentence lines; a click on a picture shows it bigger. The very first line, "Course: learn it with a practice screen" (identifier `guide-course`), opens the app's course in the browser: https://claude.ai/artifact/WdnwM4SFiXycaxHeRvNJkj. Then "Signs in this app".
- What's new: every version, newest first.
- Pictures: `guide-bar`, `guide-panel`, `guide-add`, `guide-details`, `guide-change`, `guide-settings`, each as `-day.png` and `-night.png`, in the app bundle.

## 9. Limits
- It shows what the Mac's calendars hold. If an account is only in Fantastical and not in the Mac's own Internet Accounts, its events are not seen.
- Birthdays, holidays, subscribed calendars and invitations sent by someone else cannot be changed or deleted here; the Fantastical button stays.
- Besides the reminder before a call (section 16), no alerts of its own; the calendar's own alerts keep working.
- The Fantastical button needs Fantastical installed.

## 10. Colours
Each part has its own colour (day / night):

| Part | Day | Night |
|---|---|---|
| Add (add line, green line, Add button) | #1F8F3A | #4ADE80 |
| Month and week numbers, today circle, picked ring | #2F6FDE | #6AA5FF |
| Today (heading, "in 40 min") | #C2410C | #FB923C |
| Today card (0.9) | sunny yellow (sunny yellow #F5B700 by day, #FACC15 by night (card at 26 %); sand #F5ECE0 by day, #2C2722 by night) | same family, dark-mode adjusted |
| Month and bottom line fill (0.9) | soft sand | soft sand, dark-mode adjusted |
| Tomorrow and other days (heading) | #7C3AED | #B794F6 |
| Settings, How it works, What's new | #BE185D | #F472B6 |
| Sundays and red days | #D12B2B | #FF6B6B |
| Menu bar: red top bar (something still planned today) | #DC6D66 | #DC6D66 |
| Menu bar: mosaic top bar (nothing more today) | #EC713B, #E974DB, #5D99F2, #F4DA5E | same |

App icon: white hand-drawn calendar page on calm blue #2E62C4: two rings, three small uneven dots in the top bar, a line under the top bar, one dot for today.

Calendar colours (bars, dots) are the calendar's own. The main button of a screen is always in full colour, never grey.

## 11. Signs in this app
| Sign | Meaning |
|---|---|
| Red top bar and a time, e.g. 14 with a small raised 30 | Something is still planned today; the next event starts at 14:30 |
| Red top bar and minutes, e.g. 40 with a small raised m | The next event starts in 40 minutes; shown in its last hour |
| Mosaic top bar and a plain number | Nothing more is planned today; the number is today's date |
| Small calendar without colour | The Mac has not allowed the calendars yet; the number is today's date |
| Filled blue circle | Today |
| Blue ring | The day you picked |
| Red number in the month | A Sunday or a Swedish public holiday (not the red top bar of the menu bar) |
| Grey number | A day of the month before or after |
| Up to three small dots | Events that day, in their calendar's colours |
| Number on pale blue | The week number |
| Thin coloured bar | The calendar the event belongs to |
| Pale row | The event is over |
| Orange "in 40 min" | The next event, in its last hour |
| Green line | What will be saved, or what was just added, changed or deleted |
| Small "Join" button on a row or in a reminder | The event has a video call link; a click opens the call |
| Orange word "Today" | The list of today |
| Purple word, e.g. "Tomorrow" | The list of tomorrow or of another day |
| Soft card with a thin line | The first day of the list: today in sunny yellow, a day you picked in purple |
| Soft sand fill | The month and the bottom line, kept quiet |
| Button in full colour | The main button of the screen |

## 12. Technical facts
- Bundle id `com.schabbauer.AMSCalendarMenu`. Sandboxed.
- Reads, adds, changes and deletes through Apple's EventKit with full calendar access. No network except what a Join click opens.
- Settings (shown calendars, usual calendar, open at login, the key, reminders on/off and minutes) are in the app's own preferences.
- Code: github.com/marsch124/AMS-Calendar-Menu. Delivered through TestFlight.
- Structure: `Core` (rules and their tests, no screens), `App` (screens), `Docs`, `Tools`.

## 13. What is tested
Core rule tests (`swift test --package-path Core`):
- Bar text: countdown threshold, start time, date, all-day and running events, hover text, the time inside the small calendar (`testTheTimeInsideTheSmallCalendar`), nothing more planned gives an empty text (`testNoMoreEventsToday`). The Core package has 46 tests (one replaced in 0.10, same number).
- Month: Monday first, week numbers, grey days, red days, today.
- Lists: ordering, headings, time labels, over, countdown, dots, details line.
- Add line: English and Swedish words, dates, times, ranges, defaults, preview.
- Holidays: Easter, the 13 days, moving days, two on one date.
- Join link finder: each known service, link field before place before notes, no link, a look-alike address.
- Reminder plan (`RemindersTests`, 0.7): which calls get a reminder, when it goes off, the text, the 5-minute setting.
- Change rules: empty name, end before start, all-day times, keeping the length when the start moves.
- The key's label: for example ⌃⌥C, and the rule of at least one of Control, Option or Command.
- Screen tests find things by identifier, for example `settingsTabs`, `settingsDone`, `settingsQuit`, `settingsOpenAtLogin`, `settingsUsualCalendar`, `calendarToggle-<id>`, `guidePart-<id>`, `signsBlock`, `whatsNewList`, `settingsVersion`.
- A screen test for the change page: open it from the details and find Name, Cancel and Save by identifier.

## 14. Version history
- 0.1 (1), 30 Nov 2026: first version. Everything above.
- 0.1.1 (2), 30 Nov 2026: App icon: three small dots in the top bar (his wish), not in line and not the same size; top bar a little taller. No other change.
- 0.2 (3), 30 Nov 2026: A key (⌃⌥C by default) opens the panel from anywhere, with the cursor in the add line; Settings block "Key to open the panel". Change and Delete right in the details (page "Change event", repeating events ask "Only this one" or later ones, green line reports it); no Change/Delete for read-only calendars and others' invitations. "Join" button on rows with a video call link, and a "<service> call" line in the details. Guide, signs and What's new updated. New look of the panel (his pick 3 of 4 in one picture): today first on a soft card, then tomorrow, then the month; thin type and thin lines; "Settings..." in small type.
- 0.3 (4), 1 Dec 2026: Opening the running app again toggles the panel (reopen event, same toggle as the key and the status item click); a fresh start does not open it. Guide line in "The panel" and What's new updated; no new screen, mark or colour.
- 0.4 (5), 1 Dec 2026: Menu bar item redrawn as one picture (`BarArt.label`): the app icon's small calendar with three dots in its top bar and today's date number; the text in two small light lines (7.5 points, 8.5 apart, like AMS Mail Menu). Width 43 points with text (before 73), 27 alone; the text costs 16 points (before 46). Room check measures with the new widths. What the text says, hover, clicks, panel, Settings, key and app icon unchanged. Guide, signs and What's new updated.
- 0.5 (6), 1 Dec 2026: Menu bar item gets colour (his ask: the icon colour, the mosaic on a free day; he picked "Coloured top bar" and "no date outside the icon on a free day"). Top bar red #DC6D66 = something still planned today; mosaic of four tiles (#EC713B, #E974DB, #5D99F2, #F4DA5E; mint left out, no teal) = nothing more today, and then no text: 27 points wide (before 46 with "Mon 30"); no colour = calendars not yet allowed. Dots white; rest ink, chosen from the menu bar's look. The item is drawn by the app, no longer a template image. `BarText.text` is empty when nothing more is planned. Hover, clicks, panel, Settings, key and app icon unchanged. Guide, signs and What's new updated.
- 0.6 (7), 1 Dec 2026: Drop a mail (from Apple Mail) or text on the menu bar item: page "New event from mail", filled from the mail (section 15).
- 0.10 (14), 8 Dec 2026: The time of the next event moves INSIDE the small calendar (his ask: less room in the menu bar; he picked option 1 of one picture). Red top bar: hours big, minutes small and raised ("14" with "30"); last 60 minutes: minutes big and a small raised "m"; mosaic and plain top bar: today's date as before. Nothing stands beside the item: always 26 points (before 42 to 43 with a text). Removed: the room check and the 10-minute rule (`BarPlace.hasRoom`, `StatusItemController.textFits`, `BarArt.label`, `BarArt.stacked`, `BarText.lines`); `BarText.inside(_:)` and `BarArt.mark(day:top:inside:dark:)` added. Repair of a hidden item, hover, clicks, panel and the rest unchanged. Guide part, signs (four bar rows) and What's new updated.
- 0.10.1 (15), 8 Dec 2026: How it works starts with a line that opens the app's course in the browser. What's new updated.
- 0.9.2 (13), 2 Dec 2026: Tomorrow in the panel is grey and regular weight.
- 0.9.1 (12), 2 Dec 2026: The date number in the bar mark is centred in the white area under the top bar.
- 0.9 (11), 2 Dec 2026: The panel always opens at today; today always on top on a sunny yellow card; tomorrow without a card; month and bottom line on a sand fill (section 18).
- 0.8 (10), 2 Dec 2026: Marked text into the calendar, through PopClip or the link `amscalendarmenu://new?text=…`: page "New event from text" (section 17).
- 0.7.1 (9), 1 Dec 2026: Second notification "Starts now" at the start time of a call (section 16); Settings switch "Also when it starts".
- 0.7 (8), 1 Dec 2026: Reminder before calls (section 16): a notification 5/10/15 minutes before an event with a video call link, with Join and Show buttons; Settings block "Reminders before calls".

## 15. New event from a mail (0.6)
**What can be dropped.** A mail dragged from Apple Mail onto the menu bar item (it arrives as a `.eml` file), or a piece of dragged text. Text with no mail header lines (no `Subject:`/`From:`) is taken as the body alone: no subject, no sender. Nothing is saved until Save is pressed on the page.

**How the mail is read** (`MailFile.parse`, Core). Header lines are unfolded and encoded words (`=?UTF-8?Q?...?=`, `=?...?B?...?=`) are decoded. Multipart mails are walked (depth 8); attachments are skipped. The body is the plain part, else the HTML part with tags removed; quoted-printable and base64 are decoded (UTF-8, Latin-1, Windows-1252, ASCII). The sent time is the `Date:` line. Links are every `href` in the HTML plus every web address in the text.

**Name.** The subject, cleaned (`MailEvent.cleanTitle`): no leading Re:/Fwd:/Sv:/Aw: (also repeated), no emoji, no ending such as "Starts in 1 Hour" / "is live at 7". If nothing is left: "Event from mail".

**Start.** Tried in this order:
1. A clock time in the subject or text: "1pm ET", "13:00 CET", "7:30 PM PST", "(1-2pm ET)". A bare number is no time; it needs am/pm, minutes or a time zone. If several are found, one with a zone beats one without, am/pm beats a plain number; otherwise the first.
2. A time relative to the mail: "starts in 1 hour", "in 30 minutes", "in an hour": the mail's sent time plus that, rounded to 5 minutes (only up to 24 hours).
3. Apple's date finder, for a date with a time of day ("on December 3 at 7pm"), in the Mac's own time zone, not more than a day before the sent time.
The zone word (ET/EST/EDT, CT, MT, PT, GMT/BST, UTC, CET/CEST, EET, AEST, IST, JST and some full words) is converted to the Mac's own zone, with daylight saving of that date (1pm ET on 1 Dec 2026 = 19:00 in Stockholm). No zone word = the Mac's own zone.
**Day.** A date written on the same line as the time (weekday, month name, "3 Dec", "12/3", today, tomorrow) sets the day; otherwise the day of the mail's sent time in that zone.
**End.** 1 hour after the start, unless the mail gives a range ("1-2pm ET", "1-2:30pm ET", "to", "until"); the am/pm of one side counts for both. An end not after the start is ignored.

**Fallback.** No time found: start = the next full hour after now, 1 hour long, and the page says the time was not found in the mail and must be checked. When a time is found, the page shows what it was read from ("1pm ET", "in 1 hour").

**Place.** The first video call link (Zoom, Teams, Meet and the other services of the Join finder). Mailing services hide the real link behind their own counting link; the app looks inside the tracking link: a base64 piece in the path (plain or URL-safe, with or without `=`), or an address in a `url=`-style parameter. Place = that address; the page shows the service name.

**Notes.** "From the mail of <sender>: <cleaned subject>" (sender = the name in From:, else the address), then the link on its own line.

**The page.** "New event from mail": the same fields and rules as "Change event" (name, all-day, start, end, calendar, place, notes), with Cancel and Save (Escape = Cancel). Save adds the event to the usual calendar; Cancel adds nothing.

**Not supported.** Outlook-only formats (`.msg`, `winmail.dat`, calendar attachments `.ics` read as invitations), mails with no time at all (the guess is shown), and several events in one mail: only the first/best time is used. Dates in other languages than English are only found where Apple's date finder knows them.

**Privacy.** The mail is read on the Mac only. Nothing is sent anywhere, no network, no service; the link is never opened by reading.

## 16. Reminder before calls (0.7, 0.7.1)
**What it is.** A notification from the Mac, a set number of minutes before an event that has a video call link. Nothing else in the app changed; the menu bar item, the panel and the calendars' own alerts are as before.

**Which events** (`Reminders.plan`, Core). An event gets a reminder when all of these hold:
- It has a video call link (`Join.link`: link field, then place, then notes; Zoom, Teams, Meet, FaceTime, Webex, Whereby, GoTo, Jitsi, Skype, Chime, BlueJeans).
- It is not an all-day event.
- Its reminder time (start minus the minutes) is still ahead of now. An event that starts inside the window (for example a call that starts in 6 minutes with 10 chosen) or has started gets none.
- Its reminder time is within the next 24 hours.
- Its calendar is not switched off in Settings.
**Starts now (0.7.1).** With "Also when it starts" on (`Reminders.plan(alsoAtStart:)`, default true), each such event also gets a second item at its start time: same conditions, but only that the start is still ahead and within the next 24 hours (a call inside the "before" window still gets it). Id `callnow-` + the event's id; body "Starts now · <calendar>"; title, category and the two buttons as below. Both items go away together when the event moves, is deleted or loses its link; `Reminders.eventID(of:)` gives the event id of either kind.

The list is sorted by reminder time. An event that repeats gets one reminder per occurrence, because the id holds the start.

**Identifier.** `call-` + the event's id (the Mac's event identifier + the start time in seconds). The same event can therefore never have two reminders; an event that moves gets a new id and its old reminder is removed.

**What the notification says.** Title: the name of the event. Body: "Starts at 14:30 · Home" (24-hour clock in the Mac's time zone, then the calendar's name). Sound: the Mac's default. Category "callReminder" with two buttons:
- "Join": opens the video call link with the Mac (`NSWorkspace.open`); the app does not come forward.
- "Show": brings the app forward, opens the panel on today's list with that event's details open.
A click on the body of the notification does the same as "Show". It does not join; only "Join" joins.

**When it is planned** (`ReminderCenter.sync`, `AppModel.syncReminders`). At app start, whenever the calendars change (`EKEventStoreChanged`), whenever the app reads the calendars again (opening the panel or Settings, a new day), when the Mac wakes, when the clock is changed and when Save is pressed in Settings. It reads the next 24 hours + 1 hour itself, so the month shown in the panel does not matter. The Mac's waiting reminders of the app (identifier starting `call-` or `callnow-`) are made equal to the plan: missing ones are added, ones not in the plan any more (event deleted, link taken out, calendar switched off, setting switched off, calendars not allowed) are removed, ones already waiting for the same minute are left alone. Reminders are calendar-time notifications, so the Mac delivers them even while the app is not running, until the app is next started and plans again.

**Permission.** The Mac's question "allow notifications?" (alert + sound) is asked once, the first time the plan has at least one reminder and the setting is on. If it was refused, nothing is planned and the app does not ask again; the person can switch it on under System Settings › Notifications › AMS Calendar Menu.

**Settings.** Block "Reminders before calls", under "Key to open the panel":
- Switch "Remind me before calls": on at first.
- "Minutes before": 5 | 10 | 15, a segmented picker, 10 at first; greyed while the switch is off.
- Changes wait: Cancel and Save appear (same width, Save in full colour) once either differs from what is saved; Cancel puts the saved values back; Save keeps them and re-plans at once.
- Switch "Also when it starts" (0.7.1): on at first, under the main switch; greyed while the main switch is off (the main switch off = no reminders at all). Same Cancel + Save.
- Kept in the app's own preferences: `remindBeforeCalls` (Bool), `remindMinutesBefore` (Int), `remindAtStart` (Bool, 0.7.1).
- One line under it: "A reminder comes before an event with a Zoom, Teams or Meet link, with a Join button."
- Identifiers: `remindSwitch`, `remindAtStartSwitch`, `remindMinutes`, `remindCancel`, `remindSave`.

**Guide.** Part "Reminder before calls" (picture `guide-reminders`, the Settings block, day and night, three lines); the "Join" sign now reads "Small Join button on a row or in a reminder"; the Settings part and "Good to know" mention the reminder. Picture: `--show reminders`.

**Not in pictures mode.** `--show ...` and `--sample` never create a reminder center and never touch the Mac's notifications.

**Test.** `RemindersTests.testOnlyCallsThatStartLaterGetAReminderTenMinutesBefore`: no link, all-day, running, starting inside the window, long ago and far away get none; the right one fires at the right minute with the right id and text; with 5 minutes the call 10 minutes away gets one. 0.7.1 extends it: the "starts now" items (ids `callnow-…`, body "Starts now · Home", fire at the start, also for a call inside the window), and none with the setting off.

## 17. Marked text into the calendar (0.8)
**What it is.** The person marks text in any app and presses the button "Calendar Menu" in PopClip's bar (PopClip shows a bar of buttons when text is marked). The button's picture is a small calendar with a plus. The app's panel opens under the small calendar in the menu bar, on the page "New event from text", already filled in. Nothing is saved until Save; Cancel or Escape throws it away. It is the same page as "New event from mail" (section 15), with another title.

**The link.** Scheme `amscalendarmenu`, host `new`, query item `text`: `amscalendarmenu://new?text=<the text, percent-encoded>`. It is handled in AppDelegate `application(_:open:)`. Other tools reach the same thing through it: Alfred, Apple Shortcuts, a key on the Deck Mate.

**PopClip snippet** (installed once; his is already installed):
```
#popclip
name: Calendar Menu
icon: symbol:calendar.badge.plus
url: amscalendarmenu://new?text=***
```

**The rule** (Core `MarkedText.proposal(from:now:calendar:calendarID:)`), returning the same `MailEventProposal` as the mail drop:
- A single line of at most 120 characters that `AddLine.parse` can read: read exactly like the add box. "Lunch with Karin Fri 12:30" = name "Lunch with Karin", Friday 12:30, one hour.
- Anything else (several lines, longer, or a line the add box cannot read): the mail reading (section 15) with the subject = the first line and the notes = the whole text. The time is found anywhere in the text, the same way as in a dropped mail, also with a time zone ("1pm ET") turned into the Mac's own time.
- A Zoom, Teams or Meet link (the services of the Join finder) in the text becomes the place, so the row gets the Join button after saving.
- The whole marked text is put into Notes, so nothing is lost.
- The event goes into the same calendar as the add box uses ("New events go into").

**The line under the title.** When a time was read: `Read from the text: “Fri 12:30”`, grey, with the symbol `text.cursor`. When none was found: `No time found in the text — set Starts.` in orange with the existing orange exclamation mark; the start is then the next full hour, one hour long.

**Unchanged.** Menu bar item, panel, add box, Change/Delete, the key, dropping a mail, reminders before calls.

**Privacy.** The text is read on the Mac only; nothing is sent anywhere.

**Guide.** Part "Marked text into the calendar" (id `text`, picture `guide-text`, five lines) after "A mail into the calendar"; one more line in "The menu bar". Picture: `--show text`.

**Test.** One data test, `MarkedTextTests` (Core): a single line is read like the add box; a longer text gives the first line as name, the time with its zone, the link as place and the whole text in notes; no time gives the orange note and the next full hour. One screen test finds the page "New event from text", its Cancel and Save by identifier. Checked with invented events and a test copy; a real click in PopClip on real calendars is still to be tried.

## 18. Panel starts at today (0.9)
**Fixed.** Before: a day picked in the month stayed picked overnight, and after the Mac slept the app could miss the change of day, so the card on top could say "Tue 1 Dec" above "Today Wed 2 Dec". Now: every time the panel opens the clock is read afresh, the picked day is forgotten and the month goes back to this month; at midnight (and when the day change is noticed after sleep) a picked day is forgotten too.

**Look.** Today is always on top, on a sunny yellow card (before: soft orange; same card shape as before: corners 10 points, thin line). A day picked in the month still gets a card in its own colour, purple. Tomorrow has no card and its rows sit closer together (no extra space between rows). The month and the bottom line (Settings..., the key, the version) sit on a soft sand-coloured fill, so the month is quieter.

**Unchanged.** Menu bar item, add line, Change and Delete, key, mail and marked text, reminders, Settings.

**Guide and signs.** Part "The panel" says sunny yellow, no card for tomorrow, the sand fill, and that the panel starts at today; the sign "Soft card with a thin line" says yellow for today; new sign "Soft sand fill" = the month and the bottom line, kept quiet. What's new has 0.9 (11).
