# AMS Calendar Menu 0.1 (1): specification

Mac menu bar app. It shows the next event and a small panel with the month and the lists of today and tomorrow. It replaces the menu bar icon of Fantastical for its owner. All example values in this file are invented.

## 1. What it is
- Mac only. Lives in the menu bar. No Dock icon.
- Keeps no data of its own. Events stay in the calendars already on the Mac (the same ones Fantastical and Apple's Calendar show).
- Reads and adds events through Apple's EventKit with full calendar access.

## 2. The menu bar item
- A small calendar showing today's date number, and beside it ONE short text.
- The next event is the earliest event of today that has a time and starts after now. Ties go to the shorter title in alphabetical order.
- All-day events never count. An event that is already running does not count; the bar looks ahead to the next start. An event of another day never counts.
- Minutes = time to the start, rounded up, never less than 1.
- Text:
  - minutes 60 or fewer: "40 min"
  - more than 60 minutes: the start time, for example "14:30"
  - no next event today: today's date, for example "Mon 30"
- Pointing at the item shows: "Dentist · 14:30 · in 40 min" (the "in ..." part only within the last 60 minutes), "Dentist · 14:30" when further away, or "Nothing more today".
- The item is refreshed every minute and whenever the calendars change.
- If the item is out of sight for 10 seconds and its saved place is above 1000 (the far-left group, behind the notch), it is moved back to its starting place (447 from the right end of the screen).

### A full menu bar
- On a Mac with a notch the menu bar ends at the notch. A text beside the small calendar moves every item on its left towards the notch; when the leftmost one would end up behind it, the Mac hides an item, often this one.
- So before it shows a text, the app measures: the left edge of the leftmost item in sight, minus the width of the text, must stay at least 2 points right of where the room beside the notch begins (`BarPlace.hasRoom`). If not, only the small calendar shows. The words are still under the pointer and in the panel.
- It looks again every 5 seconds and with every change, so the text comes back by itself when there is room.
- If the Mac hides the item anyway while it shows a text (for 10 seconds), the app shows only the small calendar for the next 10 minutes.
- A screen without a notch always has room.
- The item's starting place is 447 points from the right end of the screen. If the Mac ever moves its saved place to the far left group (above 1000) and it is out of sight for 10 seconds, the app puts it back there.

## 3. The panel (left click)
From top to bottom:
1. The add line with a green "Add" button.
2. The month with "<", "Today", ">".
3. The week numbers in a pale blue column at the left of the month.
4. The list of today.
5. The list of tomorrow.
6. "Settings..." at the bottom left, the version at the bottom right.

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
- Heading: "Today · Mon 30 Nov" in orange; "Tomorrow · Tue 1 Dec" in purple; any other day in purple, for example "Fri 25 Dec · Juldagen". A red day's name is added to the heading. Two holidays on one date are joined with " · ".
- Order: all-day events first, then by start time, then by title. An event shows on every day it touches.
- Row: a thin bar in the calendar's colour, the time, then the name right beside it.
- Time label: "14:30"; "all day"; "until 02:00" for an event that began the day before and ends on this day; "all day" for one that began earlier and ends later.
- Events that are over (end at or before now) are pale.
- The next event shows an orange "in 40 min" beside its name during its last 60 minutes.
- An empty day says "Nothing planned".

### 3.3 Details
- A click on a row opens its details right there: day and time (for example "Mon 30 Nov · 14:30–15:30" or "Mon 30 Nov · all day"), calendar, place, the first lines of the notes, and a button "Show day in Fantastical". A second click closes the details.
- Changing or deleting an event is done in Fantastical. The button needs Fantastical installed.

## 4. The add line
- Type one line. Day and time words can stand in any order; whatever is left is the title. No title left: nothing is saved.
- Day words, English and Swedish: today/idag, tomorrow/imorgon, weekday names (Mon, Tue ... and mån, tis, ons, tors, fre, lör, sön), the next time that weekday comes round. Connector words (at, on, kl, på, the, den) are ignored.
- Dates: "4 Dec", "Dec 4", "4/12", "2026-12-04", "4." as a day of the month; month names in English and Swedish. The next time that date comes round counts, today included.
- Times: "12", "12:30", "12.30", "kl 8", "3pm", "3 pm", "15h", and ranges "17-18.30", "12-13".
- Defaults: no day = today. No time = an all-day event. A time without an end = 1 hour.
- A green line under the add line shows what will be saved, for example: `Lunch · Fri 4 Dec · 12:00–13:00 · in "Home"`; all-day: `Lunch · Fri 4 Dec · all day · in "Home"`.
- The small calendar name beside the preview is a button that picks another calendar for this one event.
- Return or "Add" saves the event into the usual calendar (or the one picked). The line empties and a green line says "Added: Lunch · Fri 4 Dec · 12:00".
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

## 7. First start and permission
- At first start the Mac asks once whether the app may use the calendars.
- Until then the panel shows one sentence and a full-colour button "Allow calendars".
- If it was refused: a button "Open System Settings" and the words where to switch it on: Privacy & Security › Calendars › AMS Calendar Menu › Full Access.
- The Calendars block in Settings shows the same sentence and button.

## 8. Settings window
About 500 × 600, three tabs ("Settings", "How it works", "What's new") in a segmented picker. Done (full colour) and Escape close it.
- Settings: "Calendars", a tick list of all calendars grouped by account, each with its colour dot; unticked = not shown anywhere in the app; all ticked at first. "New events go into", a picker of the calendars that can take events; at first the Mac's own default calendar. "Open at login" switch, off at first. At the bottom: the version, "Quit AMS Calendar Menu", "Done".
- How it works: a guide of six parts (The menu bar, The panel, Adding an event, An event's details, Settings, Good to know), each with one picture (day and night) and at most six one-sentence lines; a click on a picture shows it bigger. Then "Signs in this app".
- What's new: every version, newest first.
- Pictures: `guide-bar`, `guide-panel`, `guide-add`, `guide-details`, `guide-settings`, each as `-day.png` and `-night.png`, in the app bundle.

## 9. Limits
- It shows what the Mac's calendars hold. If an account is only in Fantastical and not in the Mac's own Internet Accounts, its events are not seen.
- It cannot change or delete events.
- No alerts of its own; the calendar's own alerts keep working.
- The Fantastical button needs Fantastical installed.

## 10. Colours
Each part has its own colour (day / night):

| Part | Day | Night |
|---|---|---|
| Add (add line, green line, Add button) | #1F8F3A | #4ADE80 |
| Month and week numbers, today circle, picked ring | #2F6FDE | #6AA5FF |
| Today (heading, "in 40 min") | #C2410C | #FB923C |
| Tomorrow and other days (heading) | #7C3AED | #B794F6 |
| Settings, How it works, What's new | #BE185D | #F472B6 |
| Sundays and red days | #D12B2B | #FF6B6B |

App icon: white hand-drawn calendar page on calm blue #2E62C4: two rings, three small uneven dots in the top bar, a line under the top bar, one dot for today.

Calendar colours (bars, dots) are the calendar's own. The main button of a screen is always in full colour, never grey.

## 11. Signs in this app
| Sign | Meaning |
|---|---|
| Small calendar in the menu bar | The app, with today's date number. Alone, without a text: the menu bar is too full for the text |
| Minutes in the menu bar, "40 min" | Time until the next event, in its last hour |
| A time in the menu bar, "14:30" | When the next event starts |
| A date in the menu bar, "Mon 30" | Nothing more is planned today |
| Filled blue circle | Today |
| Blue ring | The day you picked |
| Red number | A Sunday or a Swedish public holiday |
| Grey number | A day of the month before or after |
| Up to three small dots | Events that day, in their calendar's colours |
| Number on pale blue | The week number |
| Thin coloured bar | The calendar the event belongs to |
| Pale row | The event is over |
| Orange "in 40 min" | The next event, in its last hour |
| Green line | What will be saved, or what was just added |
| Orange heading | The list of today |
| Purple heading | The list of tomorrow or of another day |
| Button in full colour | The main button of the screen |

## 12. Technical facts
- Bundle id `com.schabbauer.AMSCalendarMenu`. Sandboxed.
- Reads and adds through Apple's EventKit with full calendar access. No network.
- Settings (shown calendars, usual calendar, open at login) are in the app's own preferences.
- Code: github.com/marsch124/AMS-Calendar-Menu. Delivered through TestFlight.
- Structure: `Core` (rules and their tests, no screens), `App` (screens), `Docs`, `Tools`.

## 13. What is tested
Core rule tests (`swift test --package-path Core`):
- Bar text: countdown threshold, start time, date, all-day and running events, hover text.
- Month: Monday first, week numbers, grey days, red days, today.
- Lists: ordering, headings, time labels, over, countdown, dots, details line.
- Add line: English and Swedish words, dates, times, ranges, defaults, preview.
- Holidays: Easter, the 13 days, moving days, two on one date.
- Screen tests find things by identifier, for example `settingsTabs`, `settingsDone`, `settingsQuit`, `settingsOpenAtLogin`, `settingsUsualCalendar`, `calendarToggle-<id>`, `guidePart-<id>`, `signsBlock`, `whatsNewList`, `settingsVersion`.

## 14. Version history
- 0.1 (1), 30 Nov 2026: first version. Everything above.
- 0.1.1 (2), 30 Nov 2026: App icon: three small dots in the top bar (his wish), not in line and not the same size; top bar a little taller. No other change.
