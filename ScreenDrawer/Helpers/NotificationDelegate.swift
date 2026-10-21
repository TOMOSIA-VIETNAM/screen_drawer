import Foundation
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    enum Identifier: String {
        case screenshotSuccess = "DBAAD179-35A3-4C42-A424-65A8DBFCD413"
        case copyScreenshotSuccess = "3542307B-56E5-43F9-BBB2-A0D413A5B930"
        case screenshotFailed = "6F1B0C52-2E8A-4D3B-9C1E-7A4F5D2B8E61"
    }

    /// Asks once for permission to show banners; until the user allows it, notifications are silently dropped
    static func requestAuthorization(_ request: (UNAuthorizationOptions, @escaping (Bool, Error?) -> Void) -> Void = SystemNotifications.requestAuthorization) {
        request([.alert]) { _, error in
            if let error = error { LogError(error) }
        }
    }

    // Screen Draw is usually the active app when it posts, and macOS hides the banners of the active app unless asked
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler(.banner)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        didActivate(identifier: response.notification.request.identifier)
        completionHandler()
    }

    /// The user clicked the notification with this identifier
    func didActivate(identifier: String) {
        guard let id = Identifier(rawValue: identifier) else { return }

        switch id {
        case .screenshotSuccess: NotificationCenter.screenshotSuccessNotificationPressed.send()
        default: break
        }
    }

}
