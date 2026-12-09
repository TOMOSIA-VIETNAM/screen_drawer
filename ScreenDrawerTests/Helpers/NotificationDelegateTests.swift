// Screen Draw
// Copyright (C) 2023 TOMOSIA
// Based on QuickDraw, Copyright (C) Max Chuquimia
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import UserNotifications
import XCTest
@testable import Screen_Draw

/// `UNNotification` and `UNNotificationResponse` have no public initializer: these subclasses are decoded from an
/// empty archive and override the one property the delegate reads.
private final class FakeNotification: UNNotification {
    var fakeRequest: UNNotificationRequest!
    override var request: UNNotificationRequest { fakeRequest }
}

private final class FakeResponse: UNNotificationResponse {
    var fakeNotification: UNNotification!
    override var notification: UNNotification { fakeNotification }
}

private func decodedFromEmptyArchive<T: NSObject & NSCoding>(_ type: T.Type) throws -> T {
    let archiver = NSKeyedArchiver(requiringSecureCoding: false)
    archiver.finishEncoding()
    let coder = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
    coder.requiresSecureCoding = false
    return try XCTUnwrap(T(coder: coder))
}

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

    private func notification(id: String) throws -> FakeNotification {
        let notification = try decodedFromEmptyArchive(FakeNotification.self)
        notification.fakeRequest = UNNotificationRequest(identifier: id, content: UNNotificationContent(), trigger: nil)
        return notification
    }

    private func clickNotification(id: String) throws {
        let response = try decodedFromEmptyArchive(FakeResponse.self)
        response.fakeNotification = try notification(id: id)
        var completed = 0
        delegate.userNotificationCenter(.current(), didReceive: response) { completed += 1 }
        XCTAssertEqual(completed, 1, "the system must be told the response was handled")
    }

    func test_willPresent_showsBannerEvenWhileScreenDrawIsActive() throws {
        var options: [UNNotificationPresentationOptions] = []
        delegate.userNotificationCenter(.current(), willPresent: try notification(id: "any")) { options.append($0) }
        XCTAssertEqual(options, [.banner])
    }

    func test_didReceive_screenshotSuccess_sendsScreenshotPressed() throws {
        try clickNotification(id: NotificationDelegate.Identifier.screenshotSuccess.rawValue)
        XCTAssertEqual(pressedCount, 1)
    }

    func test_didReceive_otherNotifications_sendNothing() throws {
        try clickNotification(id: NotificationDelegate.Identifier.copyScreenshotSuccess.rawValue)
        try clickNotification(id: NotificationDelegate.Identifier.screenshotFailed.rawValue)
        try clickNotification(id: "something-else")
        try clickNotification(id: "")
        XCTAssertEqual(pressedCount, 0)
    }

    func test_identifiers_areDistinct() {
        let ids: [NotificationDelegate.Identifier] = [.screenshotSuccess, .copyScreenshotSuccess, .screenshotFailed]
        XCTAssertEqual(Set(ids.map(\.rawValue)).count, ids.count)
    }

    func test_requestAuthorization_asksForBannersOnly() {
        var asked: [UNAuthorizationOptions] = []
        NotificationDelegate.requestAuthorization { options, completion in
            asked.append(options)
            completion(false, NSError(domain: "test", code: 1))
            completion(true, nil)
        }
        XCTAssertEqual(asked, [.alert])
    }
}
