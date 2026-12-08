import SwiftUI
import AppKit
import CalendarMenuCore

struct SettingsView: View {
    enum Tab: String, CaseIterable { case settings = "Settings", howItWorks = "How it works", whatsNew = "What's new" }

    @ObservedObject var model: AppModel
    let close: () -> Void
    @State private var tab: Tab
    @State private var bigPicture: String?
    @Environment(\.colorScheme) private var colorScheme

    init(model: AppModel, startTab: Tab = .settings, close: @escaping () -> Void) {
        self.model = model
        self.close = close
        _tab = State(initialValue: startTab)
    }

    var body: some View {
        VStack(spacing: 8) {
            Picker("", selection: $tab) {
                ForEach(Tab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .accessibilityIdentifier("settingsTabs")

            Group {
                switch tab {
                case .settings: settingsTab
                case .howItWorks: guideTab
                case .whatsNew: whatsNewTab
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            Divider()
            bottomBar
        }
        .padding(12)
        .frame(width: 500, height: 600)
        .onExitCommand { close() }
        .background(Button("") { close() }.keyboardShortcut(.cancelAction).opacity(0).accessibilityHidden(true))
        .sheet(item: Binding(get: { bigPicture.map { BigPicture(name: $0) } }, set: { bigPicture = $0?.name })) { picture in
            VStack(spacing: 8) {
                if let image = image(named: picture.name) {
                    Image(nsImage: image).resizable().scaledToFit()
                }
                Button("Done") { bigPicture = nil }
                    .buttonStyle(MainButtonStyle(color: Look.settings))
                    .keyboardShortcut(.defaultAction)
            }
            .padding(12)
            .frame(minWidth: 500, maxWidth: 700, minHeight: 300, maxHeight: 700)
        }
    }

    private struct BigPicture: Identifiable { let name: String; var id: String { name } }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 8) {
            Text("Version \(AppModel.version)")
                .font(.caption).foregroundStyle(.secondary)
                .lineLimit(1).fixedSize()
                .accessibilityIdentifier("settingsVersion")
            Spacer()
            // Side by side, so the two buttons are the same width and height.
            Button { model.quit() } label: { Text("Quit AMS Calendar Menu").frame(width: 160) }
                .buttonStyle(SideButtonStyle(color: Look.settings))
                .accessibilityIdentifier("settingsQuit")
            Button { close() } label: { Text("Done").frame(width: 160) }
                .buttonStyle(MainButtonStyle(color: Look.settings))
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("settingsDone")
        }
    }

    // MARK: Settings tab

    private var settingsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                heading("Calendars")
                calendarsBlock
                heading("New events go into")
                Picker("", selection: Binding(get: { model.usualCalendarID ?? "" }, set: { model.setUsual($0) })) {
                    ForEach(model.calendars.filter { $0.canAdd }) { info in
                        Text("\(info.name) (\(info.account))").tag(info.id)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: 300, alignment: .leading)
                .disabled(model.access != .allowed)
                .accessibilityIdentifier("settingsUsualCalendar")
                heading("Key to open the panel")
                KeyRow(model: model)
                heading("Reminders before calls")
                ReminderRow(model: model)
                heading("Open at login")
                Toggle("Open AMS Calendar Menu when I log in", isOn: Binding(get: { model.openAtLogin }, set: { model.setOpenAtLogin($0) }))
                    .toggleStyle(.switch)
                    .accessibilityIdentifier("settingsOpenAtLogin")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var calendarsBlock: some View {
        if model.access == .allowed {
            let accounts = Dictionary(grouping: model.calendars, by: { $0.account }).keys.sorted()
            VStack(alignment: .leading, spacing: 6) {
                ForEach(accounts, id: \.self) { account in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(account).font(.caption).foregroundStyle(.secondary)
                        ForEach(model.calendars.filter { $0.account == account }) { info in
                            HStack(spacing: 6) {
                                Toggle("", isOn: Binding(get: { model.isShown(info.id) }, set: { model.setShown(info.id, $0) }))
                                    .toggleStyle(.checkbox)
                                    .labelsHidden()
                                Circle().fill(Look.calendar(info.colorHex)).frame(width: 9, height: 9)
                                Text(info.name).font(.body)
                                Spacer(minLength: 0)
                            }
                            .accessibilityElement(children: .contain)
                            .accessibilityIdentifier("calendarToggle-\(info.id)")
                        }
                    }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if model.access == .notAsked {
                    Text("The app needs your permission to show your calendars.").font(.callout)
                    Button("Allow calendars") { model.askForAccess() }
                        .buttonStyle(MainButtonStyle(color: Look.settings))
                } else {
                    Text("Calendars are switched off. Turn them on under Privacy & Security › Calendars › AMS Calendar Menu › Full Access.")
                        .font(.callout)
                    Button("Open System Settings") { model.openPrivacySettings() }
                        .buttonStyle(MainButtonStyle(color: Look.settings))
                }
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.headline).foregroundStyle(Look.settings)
    }

    // MARK: How it works

    private func image(named base: String) -> NSImage? {
        let suffix = colorScheme == .dark ? "-night" : "-day"
        guard let url = Bundle.main.url(forResource: base + suffix, withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }

    private var guideTab: some View {
        ScrollView {   // --signs (pictures only): leaves the parts out, so the signs can be photographed
            VStack(alignment: .leading, spacing: 14) {
                if let course = URL(string: "https://claude.ai/artifact/WdnwM4SFiXycaxHeRvNJkj") {
                    Link("Course: learn it with a practice screen", destination: course)
                        .font(.callout.weight(.semibold)).foregroundStyle(Look.settings)
                        .accessibilityIdentifier("guide-course")
                }
                ForEach(CommandLine.arguments.contains("--signs") ? [] : Guide.parts) { part in
                    VStack(alignment: .leading, spacing: 4) {
                        heading(part.title)
                        if let name = part.picture, let picture = image(named: name) {
                            Image(nsImage: picture)
                                .resizable().scaledToFit()
                                .frame(maxWidth: 300)
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.4), lineWidth: 0.5))
                                .onTapGesture { bigPicture = name }
                                .accessibilityAddTraits(.isButton)
                        }
                        ForEach(Array(part.lines.enumerated()), id: \.offset) { _, line in
                            Text(line).font(.callout)
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("guidePart-\(part.id)")
                }
                VStack(alignment: .leading, spacing: 6) {
                    heading("Signs in this app")
                    ForEach(Guide.signs) { sign in
                        HStack(alignment: .center, spacing: 8) {
                            SignSample(kind: sign.kind).frame(width: 64, height: 24)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(sign.name).font(.callout.weight(.bold))
                                Text(sign.meaning).font(.callout).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("signsBlock")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: What's new

    private var whatsNewTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Guide.whatsNew) { release in
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(release.version) · \(release.date)").font(.headline).foregroundStyle(Look.settings)
                        ForEach(Array(release.items.enumerated()), id: \.offset) { _, item in
                            Text(item).font(.callout)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("whatsNewList")
    }
}

/// A small drawn sample of one mark, in the colour it has in the app.
private struct SignSample: View {
    let kind: SignKind
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        switch kind {
        case .barDate: Image(nsImage: BarArt.mark(day: 30, top: .free, dark: scheme == .dark))
        case .barPlain: Image(nsImage: BarArt.mark(day: 30, top: .plain, dark: scheme == .dark))
        case .barLit:
            // The Mac's own grey highlight behind the item, as while a mail is held over it.
            Image(nsImage: BarArt.mark(day: 30, top: .planned, inside: ("14", "30"), dark: scheme == .dark))
                .padding(.horizontal, 4).padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.18)))
        case .barCountdown: Image(nsImage: BarArt.mark(day: 30, top: .planned, inside: ("40", "m"), dark: scheme == .dark))
        case .barTime: Image(nsImage: BarArt.mark(day: 30, top: .planned, inside: ("14", "30"), dark: scheme == .dark))
        case .todayCircle:
            Text("30").font(.caption.weight(.semibold)).foregroundStyle(.white)
                .frame(width: 22, height: 22).background(Circle().fill(Look.month))
        case .pickedRing:
            Text("2").font(.caption).foregroundStyle(.primary)
                .frame(width: 22, height: 22).overlay(Circle().stroke(Look.month, lineWidth: 1))
        case .redNumber: Text("25").font(.caption).foregroundStyle(Look.redDay)
        case .greyNumber: Text("29").font(.caption).foregroundStyle(.secondary)
        case .dots:
            HStack(spacing: 2) {
                Circle().fill(Look.month).frame(width: 5, height: 5)
                Circle().fill(Look.add).frame(width: 5, height: 5)
                Circle().fill(Look.today).frame(width: 5, height: 5)
            }
        case .weekNumber:
            Text("49").font(.caption).foregroundStyle(Look.month)
                .frame(width: 26, height: 20).background(RoundedRectangle(cornerRadius: 4).fill(Look.month.opacity(0.15)))
        case .colourBar: RoundedRectangle(cornerRadius: 2).fill(Look.add).frame(width: 2.5, height: 14)
        case .paleRow: Text("Lunch").font(.caption).foregroundStyle(.primary.opacity(0.35))
        case .inMinutes: Text("in 40 min").font(.caption).foregroundStyle(Look.today)
        case .greenLine: Text("Lunch · 12:00").font(.caption).foregroundStyle(Look.add)
        case .headingToday: Text("Today").font(.callout.weight(.light)).foregroundStyle(Look.today)
        case .headingTomorrow: Text("Tomorrow").font(.caption.weight(.medium)).foregroundStyle(Look.tomorrow)
        case .dayCard:
            RoundedRectangle(cornerRadius: 6).fill(Look.sunny.opacity(0.26))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Look.sunny.opacity(0.55), lineWidth: 0.5))
                .frame(width: 44, height: 20)
        case .sandFill:
            RoundedRectangle(cornerRadius: 6).fill(Look.monthFill).frame(width: 44, height: 20)
        case .joinPill: Text("Join").font(.caption.weight(.semibold)).foregroundStyle(.white)
                .padding(.horizontal, 7).padding(.vertical, 2).background(Capsule().fill(Look.today))
        case .buttonFull:
            Capsule().fill(Look.add).frame(width: 34, height: 14)
        }
    }
}

/// The keys that open the panel from anywhere: "Change…", press the new keys, then Cancel or Save.
private struct KeyRow: View {
    @ObservedObject var model: AppModel
    @State private var recording = false
    @State private var proposed: KeyCombo?
    @State private var hint: String?
    @State private var monitor: Any?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let proposed {
                HStack(spacing: 8) {
                    Text("New: \(proposed.label)").font(.body.weight(.semibold))
                    Spacer(minLength: 0)
                    Button { stop() } label: { Text("Cancel").frame(width: 70) }
                        .buttonStyle(SideButtonStyle(color: Look.settings))
                        .accessibilityIdentifier("keyCancel")
                    Button { save(proposed) } label: { Text("Save").frame(width: 70) }
                        .buttonStyle(MainButtonStyle(color: Look.settings))
                        .accessibilityIdentifier("keySave")
                }
            } else if recording {
                HStack(spacing: 8) {
                    Text("Press the new keys now.")
                    Spacer(minLength: 0)
                    Button { stop() } label: { Text("Cancel").frame(width: 70) }
                        .buttonStyle(SideButtonStyle(color: Look.settings))
                        .accessibilityIdentifier("keyCancel")
                }
            } else {
                HStack(spacing: 8) {
                    Text(model.panelKey?.label ?? "No key")
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Look.settings.opacity(0.14)))
                        .accessibilityIdentifier("keyNow")
                    Text(model.panelKey == nil ? "No key opens the panel." : "opens the panel from any app.")
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    Button { start() } label: { Text("Change\u{2026}").frame(width: 70) }
                        .buttonStyle(MainButtonStyle(color: Look.settings))
                        .accessibilityIdentifier("keyChange")
                    if model.panelKey != nil {
                        Button { hint = nil; model.setPanelKey(nil) } label: { Text("No key").frame(width: 70) }
                            .buttonStyle(SideButtonStyle(color: Look.settings))
                            .accessibilityIdentifier("keyNone")
                    }
                }
            }
            if let hint {
                Text(hint).font(.callout).foregroundStyle(.secondary).accessibilityIdentifier("keyHint")
            } else if model.panelKeyRefused {
                Text("The Mac did not take these keys. Try others.").font(.callout).foregroundStyle(.secondary).accessibilityIdentifier("keyRefused")
            }
        }
        .onDisappear { stop() }
    }

    private func start() {
        hint = nil
        recording = true
        model.pausePanelKey(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Only key presses in the Settings window count; typing anywhere else goes on as usual.
            guard event.window?.styleMask.contains(.titled) == true else { return event }
            guard let combo = HotKey.combo(from: event) else { stop(); return nil }   // Escape
            if combo.isUsable {
                endListening()
                proposed = combo
            } else {
                hint = "Hold Control, Option or Command with the key, so ordinary typing never opens the panel."
            }
            return nil
        }
    }

    private func endListening() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func stop() {
        endListening()
        if recording || proposed != nil { model.pausePanelKey(false) }
        recording = false
        proposed = nil
    }

    private func save(_ combo: KeyCombo) {
        endListening()
        recording = false
        proposed = nil
        hint = nil
        model.setPanelKey(combo)
    }
}


/// "Remind me before calls" and "Minutes before": changes wait until Save; Cancel puts the saved ones back.
struct ReminderRow: View {
    @ObservedObject var model: AppModel
    @State private var on: Bool
    @State private var minutes: Int
    @State private var atStart: Bool

    init(model: AppModel) {
        self.model = model
        _on = State(initialValue: model.remindOn)
        _minutes = State(initialValue: model.remindMinutes)
        _atStart = State(initialValue: model.remindAtStart)
    }

    private var changed: Bool { on != model.remindOn || minutes != model.remindMinutes || atStart != model.remindAtStart }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle("Remind me before calls", isOn: $on)
                .toggleStyle(.switch)
                .accessibilityIdentifier("remindSwitch")
            Toggle("Also when it starts", isOn: $atStart)
                .toggleStyle(.switch)
                .disabled(!on)
                .accessibilityIdentifier("remindAtStartSwitch")
            HStack(spacing: 8) {
                Text("Minutes before")
                Picker("", selection: $minutes) {
                    ForEach(Reminders.choices, id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 140)
                .disabled(!on)
                .accessibilityIdentifier("remindMinutes")
                Spacer(minLength: 0)
                if changed {
                    Button { on = model.remindOn; minutes = model.remindMinutes; atStart = model.remindAtStart } label: { Text("Cancel").frame(width: 70) }
                        .buttonStyle(SideButtonStyle(color: Look.settings))
                        .accessibilityIdentifier("remindCancel")
                    Button { model.setReminders(on: on, minutes: minutes, atStart: atStart) } label: { Text("Save").frame(width: 70) }
                        .buttonStyle(MainButtonStyle(color: Look.settings))
                        .accessibilityIdentifier("remindSave")
                }
            }
            Text("A reminder comes before an event with a Zoom, Teams or Meet link, with a Join button; \"Also when it starts\" adds a second one at the start time.")
                .font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
