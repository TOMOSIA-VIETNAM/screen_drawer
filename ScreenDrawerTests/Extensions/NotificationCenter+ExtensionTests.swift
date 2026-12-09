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
