import UserNotifications

/// The real notification center behind `Screenshotter` and `NotificationDelegate`; unit tests inject fakes in its place
enum SystemNotifications {
    static let deliver: (UNNotificationRequest) -> Void = { UNUserNotificationCenter.current().add($0) }

    static let removeDelivered: () -> Void = { UNUserNotificationCenter.current().removeAllDeliveredNotifications() }

    static let requestAuthorization: (UNAuthorizationOptions, @escaping (Bool, Error?) -> Void) -> Void = {
        UNUserNotificationCenter.current().requestAuthorization(options: $0, completionHandler: $1)
    }
}
