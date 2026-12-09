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

final class ResizeViewTests: XCTestCase {
    private var view: ResizeView!
    private var pushes = 0

    override func setUp() {
        super.setUp()
        view = ResizeView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        NSCursor.arrow.set()
    }

    override func tearDown() {
        // Undo the pushes made by the view so later tests start from the same cursor stack
        (0 ..< pushes).forEach { _ in NSCursor.pop() }
        NSCursor.arrow.set()
        view = nil
        super.tearDown()
    }

    private func moveCursor(to point: CGPoint, pushes count: Int) {
        view.cursorCornerPosition(point)
        pushes += count
    }

    private func rotatedUpDown(_ degrees: CGFloat) -> Data? {
        NSCursor.resizeUpDown.image.imageRotatedByDegreess(degrees: degrees).tiffRepresentation
    }

    func test_canChangeCursor_defaultsToTrue() {
        XCTAssertTrue(view.canChangeCursor)
    }

    func test_cursorCornerPosition_topOrBottomEdge_showsUpDown() {
        moveCursor(to: CGPoint(x: 50, y: 95), pushes: 1)
        XCTAssertEqual(NSCursor.current, .resizeUpDown)
        moveCursor(to: CGPoint(x: 50, y: 5), pushes: 1)
        XCTAssertEqual(NSCursor.current, .resizeUpDown)
    }

    func test_cursorCornerPosition_leftOrRightEdge_showsLeftRight() {
        moveCursor(to: CGPoint(x: 5, y: 50), pushes: 1)
        XCTAssertEqual(NSCursor.current, .resizeLeftRight)
        moveCursor(to: CGPoint(x: 95, y: 50), pushes: 1)
        XCTAssertEqual(NSCursor.current, .resizeLeftRight)
    }

    func test_cursorCornerPosition_inside_showsOpenHand() {
        moveCursor(to: CGPoint(x: 50, y: 50), pushes: 1)
        XCTAssertEqual(NSCursor.current, .openHand)
    }

    func test_cursorCornerPosition_topLeftAndBottomRight_showUpDownRotated45() {
        for point in [CGPoint(x: 5, y: 95), CGPoint(x: 95, y: 5)] {
            moveCursor(to: point, pushes: 2)
            let cursor = NSCursor.current
            XCTAssertNotEqual(cursor, .resizeUpDown)
            XCTAssertEqual(cursor.image.tiffRepresentation, rotatedUpDown(45), "\(point)")
            XCTAssertEqual(cursor.hotSpot.x, cursor.image.size.width / 2, accuracy: 0.5)
            XCTAssertEqual(cursor.hotSpot.y, cursor.image.size.height / 2, accuracy: 0.5)
        }
    }

    func test_cursorCornerPosition_topRightAndBottomLeft_showUpDownRotated135() {
        for point in [CGPoint(x: 95, y: 95), CGPoint(x: 5, y: 5)] {
            moveCursor(to: point, pushes: 2)
            XCTAssertEqual(NSCursor.current.image.tiffRepresentation, rotatedUpDown(135), "\(point)")
        }
    }

    func test_mouseMoved_whenAllowed_updatesCursorFromWindowLocation() {
        view.mouseMoved(with: fMouseEvent(.mouseMoved, at: NSPoint(x: 50, y: 50)))
        pushes += 1
        XCTAssertEqual(NSCursor.current, .openHand)
    }

    func test_mouseMoved_whenDisabled_leavesCursorAlone() {
        view.canChangeCursor = false
        view.mouseMoved(with: fMouseEvent(.mouseMoved, at: NSPoint(x: 50, y: 50)))
        XCTAssertEqual(NSCursor.current, .arrow)
    }

    func test_mouseExited_restoresArrow() {
        NSCursor.openHand.set()
        view.mouseExited(with: fMouseEvent(.mouseMoved, at: .zero))
        XCTAssertEqual(NSCursor.current, .arrow)
    }

    func test_viewDidMoveToWindow_installsOneTrackingArea() {
        let window = fHostWindow()
        window.contentView?.addSubview(view)
        XCTAssertEqual(view.trackingAreas.count, 1)
        view.removeFromSuperview()
        window.contentView?.addSubview(view)
        XCTAssertEqual(view.trackingAreas.count, 1)
    }
}
