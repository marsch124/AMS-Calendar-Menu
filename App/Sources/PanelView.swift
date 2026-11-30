import SwiftUI
import CalendarMenuCore

/// The panel under the menu bar item: the add line, the month, then today and tomorrow.
struct PanelView: View {
    @ObservedObject var model: AppModel
    /// For the guide's picture: small numbered circles on the six parts.
    var guideNumbers = false
    var openSettings: () -> Void
    @FocusState private var addFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.access == .allowed {
                addBlock.modifier(GuideNumber(1, on: guideNumbers))
                monthBlock
                listBlock
            } else {
                accessBlock
            }
            footer.modifier(GuideNumber(6, on: guideNumbers))
        }
        .padding(10)
        .frame(width: 300)
        .onAppear { addFocused = true }
    }

    // MARK: Adding

    private var addBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                TextField("Lunch Fri 12", text: $model.addText)
                    .textFieldStyle(.roundedBorder)
                    .focused($addFocused)
                    .onSubmit { model.add() }
                    .accessibilityIdentifier("addField")
                Button("Add") { model.add() }
                    .buttonStyle(MainButtonStyle(color: Look.add))
                    .accessibilityIdentifier("addButton")
            }
            addLine
                .font(.callout)
                .frame(maxWidth: .infinity, minHeight: 18, alignment: .leading)
        }
    }

    @ViewBuilder private var addLine: some View {
        if let preview = model.previewText {
            HStack(spacing: 3) {
                Text(preview + " \u{00B7} in")
                    .foregroundStyle(Look.add)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .accessibilityIdentifier("addPreview")
                Menu {
                    ForEach(model.addableCalendars) { info in
                        Button(info.name) { model.addCalendarID = info.id }
                    }
                } label: {
                    Text("\u{201C}\(model.addCalendar?.name ?? "no calendar")\u{201D}")
                        .foregroundStyle(Look.add)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Choose another calendar for this one event")
                .accessibilityIdentifier("addCalendar")
            }
        } else if let problem = model.addProblem {
            Label(problem, systemImage: "exclamationmark.circle")
                .accessibilityIdentifier("addProblem")
        } else if let note = model.addedNote {
            Text(note)
                .foregroundStyle(Look.add)
                .lineLimit(1)
                .truncationMode(.middle)
                .accessibilityIdentifier("addedNote")
        } else {
            Text("Type a name, a day and a time. Return adds it.")
                .foregroundStyle(.secondary)
        }
    }

    // MARK: The month

    private var monthBlock: some View {
        VStack(spacing: 2) {
            HStack(spacing: 10) {
                Text(model.monthTitle)
                    .font(.headline)
                    .foregroundStyle(Look.month)
                    .accessibilityIdentifier("monthTitle")
                Spacer(minLength: 0)
                Button { model.stepMonth(by: -1) } label: { Image(systemName: "chevron.left") }
                    .help("The month before")
                    .accessibilityLabel("The month before")
                    .accessibilityIdentifier("monthBefore")
                Button("Today") { model.goToday() }
                    .help("Back to this month and to today's list")
                    .accessibilityIdentifier("monthToday")
                Button { model.stepMonth(by: 1) } label: { Image(systemName: "chevron.right") }
                    .help("The month after")
                    .accessibilityLabel("The month after")
                    .accessibilityIdentifier("monthAfter")
            }
            .buttonStyle(.plain)
            .font(.callout.weight(.semibold))
            .foregroundStyle(Look.month)
            .padding(.horizontal, 2)
            .modifier(GuideNumber(2, on: guideNumbers, alignment: .top))

            HStack(spacing: 0) {
                Text("w.").frame(width: 26)
                ForEach(MonthGrid.weekdayHeads, id: \.self) { head in
                    Text(head).frame(maxWidth: .infinity)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                ForEach(model.weeks) { week in
                    HStack(spacing: 0) {
                        Text(String(week.number))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Look.month)
                            .frame(width: 26, height: 29)
                            .background(Look.month.opacity(0.10))
                            .help("Week \(week.number)")
                        ForEach(week.days) { day in
                            dayCell(day)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 5))
            .modifier(GuideNumber(3, on: guideNumbers, alignment: .leading))
        }
    }

    private func dayCell(_ day: MonthDay) -> some View {
        let picked = model.isPicked(day)
        return Button { model.pick(day) } label: {
            VStack(spacing: 1) {
                Text(String(day.number))
                    .font(.callout.weight(day.isToday ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(day.isToday ? Color.white : day.isRed ? Look.redDay : Color.primary)
                    .frame(width: 23, height: 23)
                    .background {
                        if day.isToday {
                            Circle().fill(Look.month)
                        } else if picked {
                            Circle().strokeBorder(Look.month, lineWidth: 1.5)
                        }
                    }
                HStack(spacing: 2) {
                    ForEach(model.dots(on: day.date), id: \.self) { colour in
                        Circle().fill(Look.calendar(colour)).frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity, minHeight: 29)
            .opacity(day.inMonth ? 1 : 0.35)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(day.holiday ?? "Show this day in the list below")
        .accessibilityIdentifier("day-" + Clock.dayLong(day.date, model.calendar).replacingOccurrences(of: " ", with: "-"))
    }

    // MARK: The lists

    private var listBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(model.sections.enumerated()), id: \.element.id) { index, section in
                VStack(alignment: .leading, spacing: 1) {
                    Text(section.title)
                        .font(.callout.weight(.bold))
                        .foregroundStyle(colour(of: section))
                        .padding(.horizontal, 2)
                        .accessibilityIdentifier("section-\(index)")
                    if section.rows.isEmpty {
                        Text("Nothing planned")
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 2)
                    }
                    ForEach(section.rows) { event in
                        row(event, in: section)
                    }
                }
                .modifier(GuideNumber(4 + index, on: guideNumbers))
            }
        }
    }

    private func colour(of section: DaySection) -> Color { section.kind == .today ? Look.today : Look.tomorrow }

    private func row(_ event: DayEvent, in section: DaySection) -> some View {
        let open = model.openEventID == event.id
        let countdown = DayList.countdown(event, events: model.events, now: model.now, calendar: model.calendar)
        return VStack(alignment: .leading, spacing: 2) {
            Button {
                model.openEventID = open ? nil : event.id
            } label: {
                HStack(spacing: 7) {
                    RoundedRectangle(cornerRadius: 2).fill(Look.calendar(event.colorHex)).frame(width: 4, height: 16)
                    Text(DayList.timeLabel(event, on: section.day, calendar: model.calendar))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 36, alignment: .leading)
                        .fixedSize()
                    Text(event.title).lineLimit(1)
                    if let countdown {
                        Text(countdown)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Look.today)
                            .fixedSize()
                    }
                    Spacer(minLength: 0)
                    Image(systemName: open ? "chevron.down" : "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 2)
                .padding(.horizontal, 2)
                .background(RoundedRectangle(cornerRadius: 5).fill(countdown != nil ? Look.today.opacity(0.10) : Color.clear))
                .opacity(DayList.isOver(event, now: model.now) ? 0.45 : 1)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(open ? "Close the details" : "Show the details")
            .accessibilityIdentifier("event-" + event.title)

            if open {
                VStack(alignment: .leading, spacing: 3) {
                    Label(DayList.detailTime(event, calendar: model.calendar), systemImage: "clock")
                    Label(event.calendarName, systemImage: "calendar")
                    if let place = event.place { Label(place, systemImage: "mappin.and.ellipse") }
                    if let notes = event.notes { Label(notes, systemImage: "text.alignleft").lineLimit(4) }
                    Button(model.calendarAppButton) { model.showInCalendarApp(event.start) }
                        .buttonStyle(MainButtonStyle(color: colour(of: section)))
                        .padding(.top, 2)
                        .accessibilityIdentifier("eventOpenInApp")
                }
                .font(.callout)
                .padding(.leading, 13)
                .padding(.bottom, 4)
                .accessibilityIdentifier("eventDetails")
            }
        }
    }

    // MARK: Before the Mac allows the calendars

    private var accessBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AMS Calendar Menu")
                .font(.headline)
                .foregroundStyle(Look.month)
            Text("It shows your next event in the menu bar, your month and today's list. For that it has to read the calendars on this Mac.")
                .fixedSize(horizontal: false, vertical: true)
            Button(model.access == .refused ? "Open System Settings" : "Allow calendars") { model.askForAccess() }
                .buttonStyle(MainButtonStyle(color: Look.month))
                .accessibilityIdentifier("allowCalendars")
            if model.access == .refused {
                Text("There: Privacy & Security \u{203A} Calendars \u{203A} AMS Calendar Menu \u{203A} Full Access.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Divider()
            HStack {
                Button("Settings\u{2026}") { openSettings() }
                    .buttonStyle(.plain)
                    .foregroundStyle(Look.settings)
                    .accessibilityIdentifier("openSettings")
                Spacer()
                Text(AppModel.version)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("panelVersion")
            }
            .font(.callout)
        }
    }
}

/// A small numbered circle on a part of the panel, only in the guide's picture.
struct GuideNumber: ViewModifier {
    let number: Int
    let on: Bool
    let alignment: Alignment

    init(_ number: Int, on: Bool, alignment: Alignment = .topTrailing) {
        self.number = number; self.on = on; self.alignment = alignment
    }

    func body(content: Content) -> some View {
        content.overlay(alignment: alignment) {
            if on {
                Text(String(number))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 17, height: 17)
                    .background(Circle().fill(Color(white: 0.15)))
                    .overlay(Circle().strokeBorder(.white, lineWidth: 1))
                    .offset(x: alignment == .leading ? -8 : alignment == .top ? 0 : 7, y: alignment == .leading ? 0 : -7)
            }
        }
    }
}

/// The four ways the menu bar item can look, for the guide's picture.
struct BarSampleView: View {
    let dayNumber: Int
    private let rows: [(String, String)] = [
        ("40 min", "In the last hour before your next event"),
        ("14:30", "Earlier: the time it starts"),
        ("Mon 30", "Nothing more planned today"),
        ("", "When the menu bar is too full for the text"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.0) { row in
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Image(nsImage: StatusItemController.image(day: dayNumber))
                            .renderingMode(.template)
                        if !row.0.isEmpty { Text(row.0).monospacedDigit() }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                    .frame(width: 92, alignment: .leading)
                    Text(row.1).foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .frame(width: 400, alignment: .leading)
    }
}
