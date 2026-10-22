import XCTest
@testable import Screen_Draw

final class NotificationCenterExtensionTests: XCTestCase {

    /// Each app-wide event must be its own stream, otherwise e.g. "save" would also trigger "record".
    /// (The handlers are not sent here: live view models in the test host listen to them.)
    func test_appWideHandlers_areDistinctInstances() {
        let handlers: [AnyObject] = [
            NotificationCenter.recordButtonPressed,
            NotificationCenter.saveButtonPressed,
            NotificationCenter.copyButtonPressed,
            NotificationCenter.screenshotSuccessNotificationPressed,
            NotificationCenter.selectScreenDrawNotification,
            NotificationCenter.selectShorcutsNotification,
            NotificationCenter.selectPrefercentsNotification,
            NotificationCenter.defaultColorChanged,
            NotificationCenter.isPassThrough,
        ]
        let identities = Set(handlers.map { ObjectIdentifier($0) })
        XCTAssertEqual(identities.count, handlers.count)
    }

    func test_isPassThrough_startsOff() {
        XCTAssertFalse(NotificationCenter.isPassThrough.value)
    }

    func test_appWideHandler_isSameInstanceOnEveryAccess() {
        XCTAssertTrue(NotificationCenter.saveButtonPressed === NotificationCenter.saveButtonPressed)
        XCTAssertTrue(NotificationCenter.defaultColorChanged === NotificationCenter.defaultColorChanged)
    }
}
