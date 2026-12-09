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

final class RenderableRectTests: XCTestCase {

    func test_init_thinLineAndEightResizeHandles() {
        let rect = RenderableRect(origin: CGPoint(x: 5, y: 6))

        assertEqual(rect.origin, CGPoint(x: 5, y: 6))
        XCTAssertEqual(rect.lineWidth, 1)
        XCTAssertTrue(rect.isHighlight)
        let dots: [NSView] = [rect.leftBottomDotView, rect.leftCenterDotView, rect.leftTopDotView,
                              rect.topCenterDotView, rect.bottomCenterDotView, rect.rightTopDotView,
                              rect.rightCenterDotView, rect.rightBottomDotView]
        XCTAssertTrue(dots.allSatisfy { $0.superview === rect.resizeView })
        XCTAssertEqual(rect.resizeView.subviews.count, 8)
    }

    func test_actionName_isRectangle() {
        XCTAssertEqual(RenderableRect(origin: .zero).actionName, Copy("renderable.type.rectangle"))
    }

    func test_mouseMoved_drawsRectFromOriginToPoint() {
        let rect = RenderableRect(origin: CGPoint(x: 100, y: 100))

        rect.mouseMoved(to: CGPoint(x: 300, y: 250))

        assertEqual(rect.path.bounds, CGRect(x: 100, y: 100, width: 200, height: 150))
        assertEqual(rect.frame, CGRect(x: 70, y: 70, width: 260, height: 210))
    }

    func test_mouseMoved_pointBelowLeftOfOrigin_stillCoversBothPoints() {
        let rect = RenderableRect(origin: CGPoint(x: 100, y: 100))

        rect.mouseMoved(to: CGPoint(x: 40, y: 20))

        assertEqual(rect.path.bounds, CGRect(x: 40, y: 20, width: 60, height: 80))
    }

    func test_translate_movesOriginSoLaterDragsStayAnchored() {
        let rect = RenderableRect(origin: CGPoint(x: 100, y: 100))
        rect.mouseMoved(to: CGPoint(x: 200, y: 200))

        rect.translate(by: CGPoint(x: 10, y: -20))

        assertEqual(rect.origin, CGPoint(x: 110, y: 80))
        assertEqual(rect.path.bounds, CGRect(x: 110, y: 80, width: 100, height: 100))
        rect.mouseMoved(to: CGPoint(x: 210, y: 180))
        assertEqual(rect.path.bounds, CGRect(x: 110, y: 80, width: 100, height: 100))
    }

    func test_resize_replacesPathWithRect() {
        let rect = RenderableRect(origin: .zero)
        rect.mouseMoved(to: CGPoint(x: 10, y: 10))

        rect.resize(rect: CGRect(x: 3, y: 4, width: 50, height: 60))

        assertEqual(rect.path.bounds, CGRect(x: 3, y: 4, width: 50, height: 60))
        XCTAssertTrue(rect.didUpdateSinceLastRender)
    }
}
