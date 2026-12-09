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

final class NSTrackingAreaExtensionTests: XCTestCase {

    func test_standardTrackingArea_tracksWholeViewAlways() {
        let view = NSView(frame: NSRect(x: 5, y: 5, width: 40, height: 30))
        let area = NSTrackingArea.standardTrackingArea(for: view)

        assertEqual(area.rect, view.bounds)
        XCTAssertEqual(area.options, [.activeAlways, .inVisibleRect, .mouseEnteredAndExited, .mouseMoved])
        XCTAssertTrue(area.owner === view)
        XCTAssertNil(area.userInfo)
    }

    func test_setup_replacesExistingAreasWithOneStandardArea() {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 40, height: 30))
        let old = NSTrackingArea(rect: .zero, options: [.activeInKeyWindow, .mouseMoved], owner: view, userInfo: nil)
        view.addTrackingArea(old)

        NSTrackingArea.setup(in: view)
        NSTrackingArea.setup(in: view)

        XCTAssertEqual(view.trackingAreas.count, 1)
        XCTAssertFalse(view.trackingAreas.contains(old))
        XCTAssertEqual(view.trackingAreas.first?.options, [.activeAlways, .inVisibleRect, .mouseEnteredAndExited, .mouseMoved])
    }
}
