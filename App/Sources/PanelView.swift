import SwiftUI
import CalendarMenuCore

/// The panel under the menu bar item: the add line, today on a card, tomorrow, then the month.
/// "Change" on an event turns it into the "Change event" page.
struct PanelView: View {
    @ObservedObject var model: AppModel
    /// For the guide's picture: small numbered circles on the six parts.
    var guideNumbers = false
    var openSettings: () -> Void
    @FocusState private var addFocused: Bool
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.access != .allowed {
                accessBlock
            } else if model.edit != nil {
                changePage
            } else {
                addBlock.modifier(GuideNumber(1, on: guideNumbers))
                listBlock
                // The month and the footer on a soft sand fill: there when wanted, never the loudest thing.
                VStack(spacing: 6) {
                    monthBlock
                    footer.modifier(GuideNumber(6, on: guideNumbers))
                }
                .padding(.horizontal, 6)
                .padding(.top, 6)
                .padding(.bottom, 4)
                .background(RoundedRectangle(cornerRadius: 10).fill(Look.monthFill))
            }
            if model.access != .allowed || model.edit != nil {
                footer.modifier(GuideNumber(6, on: guideNumbers))
            }
        }
        .padding(10)
        .frame(width: 300)
        .onAppear { addFocused = true }
        .onChange(of: model.opened) { addFocused = true }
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
                    .font(.body)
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
            .font(.callout)
            .foregroundStyle(Look.month)
            .padding(.horizontal, 2)
            .modifier(GuideNumber(4, on: guideNumbers, alignment: .top))

            HStack(spacing: 0) {
                Text("w.").frame(width: 26)
                ForEach(MonthGrid.weekdayHeads, id: \.self) { head in
                    Text(head).frame(maxWidth: .infinity)
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)

            VStack(spacing: 0) {
                ForEach(model.weeks) { week in
                    HStack(spacing: 0) {
                        Text(String(week.number))
                            .font(.caption)
                            .foregroundStyle(Look.month)
                            .frame(width: 26, height: 26)
                            .background(Look.month.opacity(0.07))
                            .help("Week \(week.number)")
                        ForEach(week.days) { day in
                            dayCell(day)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 5))
            .modifier(GuideNumber(5, on: guideNumbers, alignment: .leading))
        }
    }

    private func dayCell(_ day: MonthDay) -> some View {
        let picked = model.isPicked(day)
        let circle: CGFloat = 21
        let weight: Font.Weight = day.isToday ? .medium : .light
        return Button { model.pick(day) } label: {
            VStack(spacing: 1) {
                Text(String(day.number))
                    .font(.callout.weight(weight))
                    .monospacedDigit()
                    .foregroundStyle(day.isToday ? Color.white : day.isRed ? Look.redDay : Color.primary)
                    .frame(width: circle, height: circle)
                    .background {
                        if day.isToday {
                            Circle().fill(Look.month)
                        } else if picked {
                            Circle().strokeBorder(Look.month, lineWidth: 1)
                        }
                    }
                HStack(spacing: 2) {
                    ForEach(model.dots(on: day.date), id: \.self) { colour in
                        Circle().fill(Look.calendar(colour)).frame(width: 3, height: 3)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity, minHeight: 26)
            .opacity(day.inMonth ? 1 : 0.35)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(day.holiday ?? "Show this day in the list below")
        .accessibilityIdentifier("day-" + Clock.dayLong(day.date, model.calendar).replacingOccurrences(of: " ", with: "-"))
    }

    // MARK: The lists

    private var listBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(model.sections.enumerated()), id: \.element.id) { index, section in
                // The first day stands on a card of its own: that is where the eye should go.
                let card = index == 0
                VStack(alignment: .leading, spacing: card ? 2 : 0) {
                    heading(section, index: index, big: card)
                    if section.rows.isEmpty {
                        Text("Nothing planned")
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 2)
                    }
                    ForEach(section.rows) { event in
                        row(event, in: section)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(card ? 8 : 0)
                .background {
                    if card {
                        // Today: sunny yellow. A day picked in the month: that day's own colour.
                        let tint = section.kind == .today ? Look.sunny : colour(of: section)
                        RoundedRectangle(cornerRadius: 10).fill(tint.opacity(section.kind == .today ? 0.26 : 0.08))
                        RoundedRectangle(cornerRadius: 10).strokeBorder(tint.opacity(0.55), lineWidth: 0.5)
                    }
                }
                .modifier(GuideNumber(2 + index, on: guideNumbers))
            }
        }
    }

    /// "Today · Mon 30 Nov": the first word in the day's colour, the date quietly beside it.
    private func heading(_ section: DaySection, index: Int, big: Bool) -> some View {
        let parts = section.title.components(separatedBy: " \u{00B7} ")
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(parts[0])
                .font(big ? .title3.weight(.light) : .callout.weight(section.kind == .tomorrow ? .regular : .medium))
                .foregroundStyle(section.kind == .tomorrow ? AnyShapeStyle(.secondary) : AnyShapeStyle(colour(of: section)))
            Text(parts.dropFirst().joined(separator: " \u{00B7} "))
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 2)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("section-\(index)")
    }

    private func colour(of section: DaySection) -> Color { section.kind == .today ? Look.today : Look.tomorrow }

    private func row(_ event: DayEvent, in section: DaySection) -> some View {
        let open = model.openEventID == event.id
        let countdown = DayList.countdown(event, events: model.events, now: model.now, calendar: model.calendar)
        let over = DayList.isOver(event, now: model.now)
        let join = over ? nil : Join.link(event)
        let time = DayList.timeLabel(event, on: section.day, calendar: model.calendar)
        return VStack(alignment: .leading, spacing: 2) {
            Button {
                model.deleteAskID = nil
                model.openEventID = open ? nil : event.id
            } label: {
                HStack(spacing: 7) {
                    RoundedRectangle(cornerRadius: 2).fill(Look.calendar(event.colorHex))
                        .frame(width: 2.5, height: 14)
                    Text(time)
                        .font(.callout.weight(.light))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 36, alignment: .leading)
                        .fixedSize()
                    Text(event.title).lineLimit(1)
                        .fontWeight(section.kind == .tomorrow ? .regular : nil)
                        .foregroundStyle(section.kind == .tomorrow ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
                    if let countdown {
                        Text(countdown)
                            .font(.callout)
                            .foregroundStyle(Look.today)
                            .fixedSize()
                    }
                    Spacer(minLength: 0)
                    // Room for the Join button, which lies on top of the row.
                    if join != nil { Color.clear.frame(width: 38, height: 1) }
                    Image(systemName: open ? "chevron.down" : "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, model.sections.first?.id == section.id ? 2 : 0)
                .padding(.horizontal, 2)
                .background(RoundedRectangle(cornerRadius: 5).fill(countdown != nil ? Look.today.opacity(0.14) : Color.clear))
                .opacity(over ? 0.45 : 1)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(open ? "Close the details" : "Show the details")
            .accessibilityIdentifier("event-" + event.title)
            .overlay(alignment: .trailing) {
                if let join {
                    Button("Join") { model.join(event) }
                        .buttonStyle(PillButtonStyle(color: colour(of: section)))
                        .padding(.trailing, 15)
                        .help("Open the \(join.service) call")
                        .accessibilityIdentifier("join-" + event.title)
                }
            }

            if open { details(event, in: section, join: join) }
        }
    }

    private func details(_ event: DayEvent, in section: DaySection, join: JoinLink?) -> some View {
        let colour = colour(of: section)
        return VStack(alignment: .leading, spacing: 3) {
            Label(DayList.detailTime(event, calendar: model.calendar), systemImage: "clock")
            Label(event.calendarName, systemImage: "calendar")
            if let place = event.place { Label(place, systemImage: "mappin.and.ellipse").lineLimit(2) }
            if let join { Label("\(join.service) call", systemImage: "video") }
            if let notes = event.notes { Label(notes, systemImage: "text.alignleft").lineLimit(4) }
            if model.deleteAskID == event.id {
                Text("Delete \u{201C}\(event.title)\u{201D} from your calendar? It cannot be brought back.")
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
                    .accessibilityIdentifier("deleteQuestion")
                if event.repeats {
                    // An event that comes again: three choices, one below the other.
                    Button { model.delete(event, later: false) } label: { Text("Only this one").frame(maxWidth: .infinity) }
                        .buttonStyle(MainButtonStyle(color: colour))
                        .accessibilityIdentifier("deleteThis")
                    Button { model.delete(event, later: true) } label: { Text("This and all later ones").frame(maxWidth: .infinity) }
                        .buttonStyle(SideButtonStyle(color: colour))
                        .accessibilityIdentifier("deleteLater")
                    Button { model.deleteAskID = nil } label: { Text("Cancel").frame(maxWidth: .infinity) }
                        .buttonStyle(SideButtonStyle(color: colour))
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("deleteCancel")
                } else {
                    HStack(spacing: 6) {
                        Button { model.deleteAskID = nil } label: { Text("Cancel").frame(maxWidth: .infinity) }
                            .buttonStyle(SideButtonStyle(color: colour))
                            .keyboardShortcut(.cancelAction)
                            .accessibilityIdentifier("deleteCancel")
                        Button { model.delete(event, later: false) } label: { Text("Delete").frame(maxWidth: .infinity) }
                            .buttonStyle(MainButtonStyle(color: colour))
                            .accessibilityIdentifier("deleteConfirm")
                    }
                }
            } else if event.canChange {
                // Side by side: the same width and height.
                HStack(spacing: 6) {
                    Button { model.startChange(event) } label: { Text("Change").frame(maxWidth: .infinity) }
                        .buttonStyle(MainButtonStyle(color: colour, compact: true))
                        .accessibilityIdentifier("eventChange")
                    Button { model.deleteAskID = event.id } label: { Text("Delete").frame(maxWidth: .infinity) }
                        .buttonStyle(SideButtonStyle(color: colour, compact: true))
                        .accessibilityIdentifier("eventDelete")
                    Button { model.showInCalendarApp(event.start) } label: { Text(model.calendarAppButton).frame(maxWidth: .infinity) }
                        .buttonStyle(SideButtonStyle(color: colour, compact: true))
                        .help("Show this day in \(model.calendarAppButton)")
                        .accessibilityIdentifier("eventOpenInApp")
                }
                .padding(.top, 2)
            } else {
                Text("This event cannot be changed here.")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("eventFixed")
                Button(model.calendarAppButton) { model.showInCalendarApp(event.start) }
                    .buttonStyle(MainButtonStyle(color: colour))
                    .help("Show this day in \(model.calendarAppButton)")
                    .accessibilityIdentifier("eventOpenInApp")
            }
        }
        .font(.callout)
        .padding(.leading, 11)
        .padding(.bottom, 4)
        .accessibilityIdentifier("eventDetails")
    }

    // MARK: The "Change event" page

    private var editing: Binding<EventEdit> {
        Binding(get: { model.edit ?? EventEdit(title: "", start: model.now, end: model.now) }, set: { model.edit = $0 })
    }

    private var changePage: some View {
        let edit = editing
        let parts: DatePickerComponents = edit.wrappedValue.allDay ? [.date] : [.date, .hourAndMinute]
        return VStack(alignment: .leading, spacing: 8) {
            Text(model.editIsNew ? (model.newFromText ? "New event from text" : "New event from mail") : "Change event")
                .font(.title3.weight(.light))
                .foregroundStyle(Look.add)
                .accessibilityIdentifier("changeTitle")
            if model.editIsNew, let note = model.mailNote {
                Label(note, systemImage: model.mailNoteIsWarning ? "exclamationmark.circle" : (model.newFromText ? "text.cursor" : "envelope"))
                    .font(.callout)
                    .foregroundStyle(model.mailNoteIsWarning ? Color.orange : Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("mailNote")
            }
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 6) {
                GridRow {
                    Text("Name")
                    TextField("Name", text: edit.title)
                        .textFieldStyle(.roundedBorder)
                        .focused($nameFocused)
                        .onSubmit { model.saveChange() }
                        .accessibilityIdentifier("changeName")
                }
                GridRow {
                    Text("All day")
                    Toggle("", isOn: Binding(get: { edit.wrappedValue.allDay }, set: { edit.wrappedValue.setAllDay($0, calendar: model.calendar) }))
                        .toggleStyle(.switch).controlSize(.small).labelsHidden()
                        .accessibilityIdentifier("changeAllDay")
                }
                GridRow {
                    Text("Starts")
                    DatePicker("", selection: Binding(get: { edit.wrappedValue.start }, set: { edit.wrappedValue.moveStart(to: $0) }), displayedComponents: parts)
                        .datePickerStyle(.stepperField).labelsHidden()
                        .accessibilityIdentifier("changeStarts")
                }
                GridRow {
                    Text("Ends")
                    DatePicker("", selection: edit.end, displayedComponents: parts)
                        .datePickerStyle(.stepperField).labelsHidden()
                        .accessibilityIdentifier("changeEnds")
                }
                GridRow {
                    Text("Calendar")
                    Picker("", selection: edit.calendarID) {
                        ForEach(model.addableCalendars) { info in Text(info.name).tag(info.id) }
                    }
                    .labelsHidden()
                    .accessibilityIdentifier("changeCalendar")
                }
                if model.editEvent?.repeats == true {
                    GridRow {
                        Text("Change")
                        Picker("", selection: $model.editLater) {
                            Text("Only this one").tag(false)
                            Text("This and all later ones").tag(true)
                        }
                        .labelsHidden()
                        .accessibilityIdentifier("changeLater")
                    }
                }
                GridRow {
                    Text("Place")
                    TextField("Place", text: edit.place)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("changePlace")
                }
                GridRow {
                    Text("Notes")
                    TextField("Notes", text: edit.notes, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(2...4)
                        .accessibilityIdentifier("changeNotes")
                }
            }
            .environment(\.calendar, model.calendar)
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.timeZone, model.calendar.timeZone)
            if let problem = model.editProblem {
                Label(problem, systemImage: "exclamationmark.circle")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("changeProblem")
            }
            // Side by side: the same width and height.
            HStack(spacing: 6) {
                Button { model.cancelChange() } label: { Text("Cancel").frame(maxWidth: .infinity) }
                    .buttonStyle(SideButtonStyle(color: Look.add))
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("changeCancel")
                Button { model.saveChange() } label: { Text("Save").frame(maxWidth: .infinity) }
                    .buttonStyle(MainButtonStyle(color: Look.add))
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("changeSave")
            }
        }
        .onAppear { nameFocused = true }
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
                    .font(.caption)
                    .foregroundStyle(Look.settings)
                    .accessibilityIdentifier("openSettings")
                Spacer()
                if let key = model.panelKey {
                    Text("Opens with \(key.label)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("panelKeyHint")
                    Spacer()
                }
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
    @Environment(\.colorScheme) private var scheme
    private let rows: [(BarArt.Top, String, String)] = [
        (.planned, "40 min", "In the last hour before your next event"),
        (.planned, "14:30", "Earlier: the time it starts"),
        (.free, "", "Nothing more planned today"),
        (.planned, "", "When the menu bar is too full for the text"),
        (.plain, "", "Before the Mac has allowed the calendars"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.2) { row in
                HStack(spacing: 10) {
                    HStack(spacing: 0) {
                        Image(nsImage: BarArt.label(day: dayNumber, top: row.0, text: BarText.lines(row.1), dark: scheme == .dark))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                    .frame(width: 60, alignment: .leading)
                    Text(row.2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .frame(width: 400, alignment: .leading)
    }
}
