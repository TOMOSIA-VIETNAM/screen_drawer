import Foundation

extension NotificationCenter {
    // These can act like strongly-typed NSNotifications
    static let recordButtonPressed: Handler<Void> = .init()
    static let saveButtonPressed: Handler<Void> = .init()
    static let copyButtonPressed: Handler<Void> = .init()
    static let screenshotSuccessNotificationPressed: Handler<Void> = .init()
    static let selectScreenDrawNotification: Handler<Void> = .init()
    static let selectShorcutsNotification: Handler<Void> = .init()
    static let selectPrefercentsNotification: Handler<Void> = .init()
    static let defaultColorChanged: Handler<Int> = .init()
    /// Click-through mode: the drawings stay on screen while clicks and keys reach the apps underneath
    static let isPassThrough: Watchable<Bool> = .init(false)

}
