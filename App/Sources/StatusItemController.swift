import AppKit
import Combine
import SwiftUI
import CalendarMenuCore

/// The item in the menu bar: the small calendar of the app icon (three dots in its top bar, today's date number below)
/// and one short text beside it in two small lines ("40" over "min", "14:" over "30").
/// Its top bar is red while something is still planned today; when nothing more is, it is a mosaic and no text
/// stands beside it. In a menu bar too full for the text, the small calendar alone.
/// A click opens the panel; a right-click opens a short menu.
final class StatusItemController: NSObject, NSPopoverDelegate {
    private var item: NSStatusItem!
    private let popover = NSPopover()
    private let model: AppModel
    private let openSettingsAction: () -> Void
    private var bag = Set<AnyCancellable>()
    private var drawnKey = ""
    /// Whether the item shows its text right now (false: the small calendar alone).
    private var showsText = false
    /// Tells when the menu bar turns light or dark, so the lines and the text are drawn in the right colour.
    private var lookWatch: NSKeyValueObservation?
    private var placeTimer: Timer?
    /// Since when the item has been out of sight (nil while it is seen).
    private var unseenSince: Date?
    private var repairing = false
    /// After the Mac hid the item while it showed its text: no text until then.
    private var squeezedUntil: Date?
    /// The app that had the keyboard when the panel opened; it gets it back when the panel closes.
    private var previousApp: NSRunningApplication?

    static let autosaveName = "calendarMenu"
    static let placeKey = "NSStatusItem Preferred Position \(autosaveName)"
    /// The right-click menu: "Settings…", a line, "Quit AMS Calendar Menu".
    static let rightMenuTitles = ["Settings\u{2026}", "Quit AMS Calendar Menu"]

    init(model: AppModel, openSettings: @escaping () -> Void) {
        self.model = model
        self.openSettingsAction = openSettings
        super.init()
        popover.behavior = .transient
        popover.delegate = self
        let host = NSHostingController(rootView: PanelView(model: model, openSettings: { [weak self] in
            self?.popover.performClose(nil)
            openSettings()
        }))
        // The panel grows and shrinks with the month and the lists and stays under the menu bar.
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        // The very first start: a place in sight, not behind the notch where a new item would land.
        if UserDefaults.standard.object(forKey: Self.placeKey) == nil {
            UserDefaults.standard.set(BarPlace.home, forKey: Self.placeKey)
        }
        makeItem()
        model.onPanelKey = { [weak self] in self?.toggle() }
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in self?.keepInSight() }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        placeTimer = timer
        // Every redraw of a menu bar item costs the Mac a little, so it is drawn only when its date or text changes.
        model.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.redraw(force: false) }
            .store(in: &bag)
        redraw(force: true)
    }

    private func makeItem() {
        // The new item gets its name before an old one (after a repair) is let go:
        // letting go of an old item whose name is not in use any more makes the Mac forget the saved place.
        let fresh = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        fresh.autosaveName = Self.autosaveName
        item = fresh
        if let button = item.button {
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            // The small calendar and the text are one picture (BarArt.label); the button has no title of its own.
            button.imagePosition = .imageOnly
            button.setAccessibilityIdentifier("calendarMenuStatusItem")
            // A mail (or a piece of text) dropped on the item becomes a new event. A see-through layer over the button
            // takes the drop; clicks go straight on to the button underneath.
            let drop = MailDropView(frame: button.bounds)
            drop.autoresizingMask = [.width, .height]
            drop.owner = self
            button.addSubview(drop)
            lookWatch = button.observe(\.effectiveAppearance) { [weak self] _, _ in
                DispatchQueue.main.async { self?.redraw(force: true) }
            }
        }
    }

    private func redraw(force: Bool) {
        guard let button = item?.button else { return }
        var text = model.access == .allowed ? model.barText : ""
        // A full menu bar: the text is left out and only the small calendar shows. The words stay under the pointer.
        if !text.isEmpty && !textFits(text, in: button) { text = "" }
        let top = model.barTop
        // The picture brings its own colours, so its lines and text follow the menu bar's look: white on a dark bar.
        let dark = button.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua, .vibrantLight, .vibrantDark]).map {
            $0 == .darkAqua || $0 == .vibrantDark
        } ?? false
        let key = "\(model.dayNumber)|\(text)|\(top)|\(dark)"
        button.toolTip = model.barHover
        guard force || key != drawnKey else { return }
        drawnKey = key
        button.image = BarArt.label(day: model.dayNumber, top: top, text: BarText.lines(text), dark: dark)
        showsText = !text.isEmpty
    }

    /// Whether the menu bar has room for the text beside the small calendar.
    /// On a Mac with a notch every item left of this one moves towards the notch by the text's width; when the leftmost
    /// would end up behind it, the Mac hides an item — often this one. Without a notch there is always room.
    private func textFits(_ text: String, in button: NSStatusBarButton) -> Bool {
        if squeezedUntil.map({ Date() < $0 }) == true { return false }
        guard let screen = button.window?.screen ?? NSScreen.main, let right = screen.auxiliaryTopRightArea else { return true }
        // How much wider the two small lines make the item: the room before them and their own width.
        let lines = BarText.lines(text)
        let textWidth = Double(BarArt.gap + BarArt.stacked(top: lines.top, bottom: lines.bottom, dark: false).size.width)
        guard let leftmost = Self.leftmostItem(on: screen) else { return true }
        // How much wider the item gets: nothing while it already shows a text, the text's width while it shows
        // only the small calendar, and its whole width while it is not in the bar yet (or out of sight).
        let inSight = button.window?.occlusionState.contains(.visible) == true
        let extra: Double
        if !inSight { extra = BarArt.aloneWidth + textWidth } else if !showsText { extra = textWidth } else { extra = 0 }
        return BarPlace.hasRoom(leftmost: leftmost, limit: Double(right.minX), extra: extra)
    }

    /// The left edge of the leftmost menu bar item that is in sight on a screen.
    private static func leftmostItem(on screen: NSScreen) -> Double? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return nil }
        var leftmost: Double?
        for window in list where (window[kCGWindowLayer as String] as? Int) == 25 {
            guard let bounds = window[kCGWindowBounds as String] as? [String: Any],
                  let x = bounds["X"] as? Double, let height = bounds["Height"] as? Double, height <= 40,
                  x >= Double(screen.frame.minX), x < Double(screen.frame.maxX) else { continue }
            leftmost = min(leftmost ?? x, x)
        }
        return leftmost
    }

    /// The Mac can move the item's saved place to the far left of the bar, where it is out of sight
    /// (behind the notch or in a hidden part). After 10 seconds unseen it goes back to its starting place.
    private func keepInSight() {
        guard !repairing, !popover.isShown, let item else { return }
        let visible = item.button?.window?.occlusionState.contains(.visible) == true
        if visible { unseenSince = nil } else if unseenSince == nil { unseenSince = Date() }
        // Out of sight with its text for 10 seconds: the bar got fuller. Only the small calendar for the next 10 minutes.
        if !visible, showsText, let since = unseenSince, Date().timeIntervalSince(since) >= BarPlace.patience {
            squeezedUntil = Date().addingTimeInterval(600)
            unseenSince = nil
        }
        // The text comes and goes with the room in the bar, so look again every few seconds.
        redraw(force: false)
        let saved = (UserDefaults.standard.object(forKey: Self.placeKey) as? NSNumber)?.doubleValue
        let unseen = unseenSince.map { Date().timeIntervalSince($0) } ?? 0
        guard BarPlace.needsRepair(saved: saved, visible: visible, unseenSeconds: unseen) else { return }
        NSStatusBar.system.removeStatusItem(item)
        repairing = true
        unseenSince = nil
        // The Mac forgets a removed item's place a moment after removing it; write the place after that.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self else { return }
            autoreleasepool { self.item = nil }
            UserDefaults.standard.set(BarPlace.home, forKey: Self.placeKey)
            self.makeItem()
            self.repairing = false
            self.redraw(force: true)
        }
    }

    /// A left click opens the panel; a right click or control-click opens the short menu.
    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            toggle()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let settings = NSMenuItem(title: Self.rightMenuTitles[0], action: #selector(rightSettings), keyEquivalent: "")
        settings.setAccessibilityIdentifier("calendarMenuRightSettings")
        let quit = NSMenuItem(title: Self.rightMenuTitles[1], action: #selector(rightQuit), keyEquivalent: "")
        quit.setAccessibilityIdentifier("calendarMenuRightQuit")
        for entry in [settings, .separator(), quit] {
            if entry.action != nil { entry.target = self }
            menu.addItem(entry)
        }
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    @objc private func rightSettings() { openSettingsAction() }
    @objc private func rightQuit() { model.quit() }

    @objc func toggle() {
        guard let button = item?.button else { return }
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        model.refresh()
        model.panelOpened()
        previousApp = NSWorkspace.shared.frontmostApplication
        // The add line wants the keyboard, so the app comes forward while the panel is open.
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    /// "Show" in a reminder: the panel opens with that event's details.
    func showEvent(_ id: String) {
        if !popover.isShown { toggle() }
        model.showEvent(id)
    }

    /// Text marked in another app (the PopClip button): the panel opens on "New event from text".
    func newEvent(fromText text: String) {
        if !popover.isShown { toggle() }
        model.startFromText(text)
    }

    // MARK: A mail dropped on the item

    func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        // What the dragging app hands over, kept for the next fix when a mail app's drag is not understood.
        UserDefaults.standard.set((sender.draggingPasteboard.types ?? []).map(\.rawValue), forKey: "lastDropTypes")
        guard MailDrop.canRead(sender.draggingPasteboard) else { return [] }
        // The small calendar lights up: let go to make an event.
        item?.button?.highlight(true)
        return .copy
    }

    func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        MailDrop.canRead(sender.draggingPasteboard) ? .copy : []
    }

    func draggingExited(_ sender: NSDraggingInfo?) { item?.button?.highlight(false) }

    func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        item?.button?.highlight(false)
        MailDrop.read(sender.draggingPasteboard) { [weak self] mail in
            guard let self else { return }
            if !self.popover.isShown { self.toggle() }
            if let mail { self.model.startFromMail(mail) } else { self.model.mailNotRead() }
        }
        return true
    }

    func concludeDragOperation(_ sender: NSDraggingInfo?) { item?.button?.highlight(false) }

    func popoverDidClose(_ notification: Notification) {
        // Whoever had the keyboard before gets it back — unless Settings was opened from the panel.
        if NSApp.windows.contains(where: { $0.isVisible && $0.styleMask.contains(.titled) }) { return }
        if let previousApp, previousApp != NSRunningApplication.current { previousApp.activate() }
        previousApp = nil
    }
}

/// The see-through layer over the menu bar button that takes dropped mails. Clicks pass on to the button.
final class MailDropView: NSView {
    weak var owner: StatusItemController?

    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes(MailDrop.types)
    }
    required init?(coder: NSCoder) { nil }

    override func mouseDown(with event: NSEvent) { superview?.mouseDown(with: event) }
    override func mouseUp(with event: NSEvent) { superview?.mouseUp(with: event) }
    override func rightMouseDown(with event: NSEvent) { superview?.rightMouseDown(with: event) }
    override func rightMouseUp(with event: NSEvent) { superview?.rightMouseUp(with: event) }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { owner?.draggingEntered(sender) ?? [] }
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { owner?.draggingUpdated(sender) ?? [] }
    override func draggingExited(_ sender: NSDraggingInfo?) { owner?.draggingExited(sender) }
    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { true }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool { owner?.performDragOperation(sender) ?? false }
    override func concludeDragOperation(_ sender: NSDraggingInfo?) { owner?.concludeDragOperation(sender) }
}
