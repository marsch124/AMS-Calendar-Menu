import AppKit
import SwiftUI
import CalendarMenuCore

/// AMS Calendar Menu: a menu bar app with no Dock icon and no main window.
///
/// For pictures and screen tests it can show one of its screens in an ordinary window instead of the menu bar,
/// always with invented events:
///   --show panel|add|details|change|delete|mail|text|refused|settings|reminders|guide|whatsnew|bar   [--numbers] [--day|--night]
@main
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var model: AppModel!
    private var status: StatusItemController?
    private var settingsWindow: NSWindow?
    private var showWindow: NSWindow?
    /// Marked text that arrived before the menu bar item was ready (the link started the app).
    private var waitingText: String?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let arguments = CommandLine.arguments
        if arguments.contains("--night") { NSApp.appearance = NSAppearance(named: .darkAqua) }
        if arguments.contains("--day") { NSApp.appearance = NSAppearance(named: .aqua) }
        if let index = arguments.firstIndex(of: "--show"), index + 1 < arguments.count {
            model = AppModel(sample: true)
            show(arguments[index + 1], numbers: arguments.contains("--numbers"))
            return
        }
        model = AppModel(sample: arguments.contains("--sample"))
        if arguments.contains("--sample") && arguments.contains("--free") { model.pretendFreeDay() }
        status = StatusItemController(model: model, openSettings: { [weak self] in self?.openSettings() })
        if !arguments.contains("--sample") {
            let reminders = ReminderCenter()
            reminders.onShow = { [weak self] id in self?.status?.showEvent(id) }
            model.reminderCenter = reminders
            model.syncReminders()
        }
        if let text = waitingText {
            waitingText = nil
            // A moment for the menu bar item to take its place, so the panel opens under it.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.status?.newEvent(fromText: text) }
        }
    }

    /// A link `amscalendarmenu://new?text=…` — the PopClip button, Alfred, a Shortcut: the panel opens on
    /// "New event from text", filled from that text. Nothing is saved until Save.
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let text = urls.lazy.compactMap({ MarkedText.text(from: $0) }).first else { return }
        if let status { status.newEvent(fromText: text) } else if showWindow == nil { waitingText = text }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { showWindow != nil }

    /// Opening the app again while it runs — from Alfred, Spotlight, the Finder or a Deck Mate key — opens the panel,
    /// or closes it when it is open: the same as the key. A fresh start (at login) never opens it.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        status?.toggle()
        return false
    }

    // MARK: Settings

    private func openSettings(tab: SettingsView.Tab = .settings) {
        if settingsWindow == nil {
            let content = NSHostingController(rootView: SettingsView(model: model, startTab: tab, close: { [weak self] in
                self?.settingsWindow?.close()
            }))
            let window = NSWindow(contentViewController: content)
            window.title = "AMS Calendar Menu"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        model.refresh()
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.orderFrontRegardless()
    }

    func windowWillClose(_ notification: Notification) {
        if (notification.object as? NSWindow) === settingsWindow {
            settingsWindow = nil
            // Should Settings close while new keys are being pressed, the key that opens the panel is switched on again.
            model.pausePanelKey(false)
        }
    }

    // MARK: One screen in a window, for pictures and screen tests

    private func show(_ what: String, numbers: Bool) {
        let content: NSViewController
        switch what {
        case "settings": content = NSHostingController(rootView: SettingsView(model: model, startTab: .settings, close: {}))
        case "guide": content = NSHostingController(rootView: SettingsView(model: model, startTab: .howItWorks, close: {}))
        case "whatsnew": content = NSHostingController(rootView: SettingsView(model: model, startTab: .whatsNew, close: {}))
        case "reminders":
            // The Settings row of the reminders, with a window of its own for the picture.
            let host = NSHostingController(rootView: VStack(alignment: .leading, spacing: 6) {
                Text("Reminders before calls").font(.headline).foregroundStyle(Look.settings)
                ReminderRow(model: model)
            }.padding(12).frame(width: 500))
            host.safeAreaRegions = []
            content = host
        case "bar":
            let host = NSHostingController(rootView: BarSampleView(dayNumber: model.dayNumber))
            host.safeAreaRegions = []
            content = host
        default:
            if what == "add" { model.stage(addText: "Lunch Fri 12") }
            if what == "details" { model.stage(openEvent: "Dentist") }
            if what == "change" { model.stage(changeEvent: "Dentist") }
            if what == "delete" { model.stage(deleteEvent: "Dentist") }
// Invented text, as marked in another app and sent with the PopClip button.
            if what == "text" { model.startFromText("Lunch with Karin Fri 12:30") }
                        if what == "mail" {
                // An invented mail, as one dropped from Apple Mail: a class at 1pm New York time with a Zoom link.
                model.startFromMail(MailFile.parse("""
                Subject: Pottery Live Class starts in 1 hour
                From: Clay Studio <hello@example.com>
                Date: Mon, 30 Nov 2026 12:50:00 -0500

                See you all at 1pm ET. Here is the link to join:
                https://us02web.zoom.us/j/12345678901?pwd=example
                """))
            }
            let panel = PanelView(model: what == "refused" ? AppModel.refusedSample() : model, guideNumbers: numbers, openSettings: {})
            let host = NSHostingController(rootView: panel)
            host.sizingOptions = [.preferredContentSize]
            host.safeAreaRegions = []
            content = host
        }
        let window = NSWindow(contentViewController: content)
        window.title = "AMS Calendar Menu"
        // A plain sheet of the screen itself, without a title bar, so the picture shows what the panel shows.
        if !["settings", "guide", "whatsnew"].contains(what) {
            window.styleMask = [.titled, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] { window.standardWindowButton(kind)?.isHidden = true }
        }
        window.isReleasedWhenClosed = false
        window.center()
        showWindow = window
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }
}

extension AppModel {
    /// The panel as it looks before the Mac has allowed the calendars.
    static func refusedSample() -> AppModel {
        let model = AppModel(sample: true)
        model.pretendNoAccess()
        return model
    }
}
