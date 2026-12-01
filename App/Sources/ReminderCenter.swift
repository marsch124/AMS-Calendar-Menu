import AppKit
import UserNotifications
import CalendarMenuCore

/// The reminders before video calls, as the Mac's own notifications.
/// It keeps the Mac's list of waiting reminders equal to the plan the rules made (`Reminders.plan`):
/// new ones are added, ones whose event moved, was deleted or lost its link are taken away.
/// A second one comes at the start time ("Starts now") with the same buttons.
/// A reminder has two buttons: "Join" opens the call, "Show" opens the panel at the event; a click on the reminder itself opens the panel.
final class ReminderCenter: NSObject, UNUserNotificationCenterDelegate {
    static let categoryID = "callReminder"
    static let joinAction = "join", showAction = "show"

    /// Opens the panel at an event; set by the app.
    var onShow: ((String) -> Void)?
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
        let join = UNNotificationAction(identifier: Self.joinAction, title: "Join", options: [])
        let show = UNNotificationAction(identifier: Self.showAction, title: "Show", options: [.foreground])
        center.setNotificationCategories([UNNotificationCategory(identifier: Self.categoryID, actions: [join, show], intentIdentifiers: [], options: [])])
    }

    /// Makes the Mac's waiting reminders equal to `plan`. The Mac's question "allow notifications?" comes once,
    /// the first time there is something to remind of.
    func sync(_ plan: [CallReminder]) {
        center.getNotificationSettings { [weak self] settings in
            guard let self else { return }
            switch settings.authorizationStatus {
            case .notDetermined:
                guard !plan.isEmpty else { return }
                self.center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    if granted { self.apply(plan) }
                }
            case .denied:
                return
            default:
                self.apply(plan)
            }
        }
    }

    private func apply(_ plan: [CallReminder]) {
        let wanted = Dictionary(plan.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        center.getPendingNotificationRequests { [weak self] pending in
            guard let self else { return }
            let ours = pending.filter { id in Reminders.prefixes.contains { id.identifier.hasPrefix($0) } }
            let stale = ours.map(\.identifier).filter { wanted[$0] == nil }
            if !stale.isEmpty { self.center.removePendingNotificationRequests(withIdentifiers: stale) }
            let calendar = Clock.calendar()
            let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
            for reminder in plan {
                let components = calendar.dateComponents(parts, from: reminder.fire)
                // Already waiting for the same minute: leave it.
                if let waiting = ours.first(where: { $0.identifier == reminder.id }),
                   let trigger = waiting.trigger as? UNCalendarNotificationTrigger, trigger.dateComponents == components { continue }
                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.body
                content.sound = .default
                content.categoryIdentifier = Self.categoryID
                content.userInfo = ["join": reminder.join.absoluteString, "event": Reminders.eventID(of: reminder.id)]
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                self.center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
            }
        }
    }

    // MARK: Buttons and clicks

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let action = response.actionIdentifier
        DispatchQueue.main.async {
            if action == Self.joinAction {
                if let text = info["join"] as? String, let url = URL(string: text) { NSWorkspace.shared.open(url) }
            } else if action == Self.showAction || action == UNNotificationDefaultActionIdentifier {
                if let id = info["event"] as? String { self.onShow?(id) }
            }
            completionHandler()
        }
    }

    /// While the app itself is in front, the reminder still shows.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
