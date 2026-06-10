import Foundation
import UserNotifications

public final class NotificationScheduler {
    public init() {}

    public var isAvailable: Bool {
        Bundle.main.bundleIdentifier != nil
    }

    public func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }

        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        guard isAvailable else { return .notDetermined }

        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    public func scheduleDailyReminder(hour: Int, minute: Int) async {
        guard isAvailable else { return }

        let content = UNMutableNotificationContent()
        content.title = "Review today's tasks"
        content.body = "Open your todo list and choose what matters today."
        content.sound = .default

        var date = DateComponents()
        date.hour = hour
        date.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: "daily-reminder", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(request)
    }

    public func cancelDailyReminder() {
        guard isAvailable else { return }

        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily-reminder"])
    }

    public func schedulePomodoroComplete() async {
        guard isAvailable else { return }

        let content = UNMutableNotificationContent()
        content.title = "Pomodoro complete"
        content.body = "Nice focus session. Time for a break."
        content.sound = .default

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }
}
