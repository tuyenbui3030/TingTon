import Foundation
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()

    /// Registers the reminder category with its two quick actions.
    static func registerCategories() {
        let silence = UNNotificationAction(identifier: NotificationIDs.actionSilence1h,
                                           title: "Im 1 tiếng",
                                           options: [],
                                           icon: UNNotificationActionIcon(systemImageName: "bell.slash"))
        let snooze = UNNotificationAction(identifier: NotificationIDs.actionSnooze10,
                                          title: "Nhắc lại sau 10 phút",
                                          options: [],
                                          icon: UNNotificationActionIcon(systemImageName: "clock.arrow.circlepath"))
        let category = UNNotificationCategory(identifier: NotificationIDs.categoryReminder,
                                              actions: [silence, snooze],
                                              intentIdentifiers: [],
                                              options: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    // Foreground presentation.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        let content = notification.request.content
        let lineID = content.userInfo[NotificationIDs.userInfoLineID] as? String
        let category = content.userInfo[NotificationIDs.userInfoCategory] as? String
        let hasSound = content.sound != nil
        let isPassive = content.interruptionLevel == .passive

        if let lineID = lineID, let category = category {
            await MainActor.run {
                AppModel.shared.recordLine(lineID: lineID, categoryRaw: category)
            }
        }
        if isPassive { return [.list] }
        return hasSound ? [.banner, .list, .sound] : [.banner, .list]
    }

    // Tap / action button.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let lineID = content.userInfo[NotificationIDs.userInfoLineID] as? String
        let category = content.userInfo[NotificationIDs.userInfoCategory] as? String
        let reminderID = (content.userInfo[NotificationIDs.userInfoReminderID] as? String).flatMap { UUID(uuidString: $0) }
        let action = response.actionIdentifier

        await MainActor.run {
            if let lineID = lineID, let category = category {
                AppModel.shared.recordLine(lineID: lineID, categoryRaw: category)
            }
            AppModel.shared.handle(action: action, reminderID: reminderID)
        }
    }
}
