//
//  NotificationDelegateTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NotificationDelegateTests: XCTestCase {

    private let delegate = NotificationDelegate()
    private var owner: NSObject!
    private var pressedCount = 0

    override func setUp() {
        super.setUp()
        owner = NSObject()
        pressedCount = 0
        // The only other listener is Screenshotter.shared, which does nothing until it has saved a screenshot
        NotificationCenter.screenshotSuccessNotificationPressed.value(owner) { [weak self] in self?.pressedCount += 1 }
    }

    override func tearDown() {
        owner = nil
        super.tearDown()
    }

    private func notification(id: String?) -> NSUserNotification {
        let notification = NSUserNotification()
        notification.identifier = id
        return notification
    }

    func test_shouldPresent_alwaysTrue() {
        XCTAssertTrue(delegate.userNotificationCenter(.default, shouldPresent: notification(id: nil)))
    }

    func test_didActivate_screenshotSuccess_sendsScreenshotPressed() {
        delegate.userNotificationCenter(.default, didActivate: notification(id: NotificationDelegate.Identifier.screenshotSuccess.rawValue))
        XCTAssertEqual(pressedCount, 1)
    }

    func test_didActivate_copySuccess_sendsNothing() {
        delegate.userNotificationCenter(.default, didActivate: notification(id: NotificationDelegate.Identifier.copyScreenshotSuccess.rawValue))
        XCTAssertEqual(pressedCount, 0)
    }

    func test_didActivate_unknownOrMissingIdentifier_sendsNothing() {
        delegate.userNotificationCenter(.default, didActivate: notification(id: "something-else"))
        delegate.userNotificationCenter(.default, didActivate: notification(id: nil))
        XCTAssertEqual(pressedCount, 0)
    }

    func test_identifiers_areDistinct() {
        XCTAssertNotEqual(NotificationDelegate.Identifier.screenshotSuccess.rawValue,
                          NotificationDelegate.Identifier.copyScreenshotSuccess.rawValue)
    }
}
