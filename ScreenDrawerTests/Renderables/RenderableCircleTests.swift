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

final class RenderableCircleTests: XCTestCase {

    func test_init_fourCornerResizeHandles() {
        let circle = RenderableCircle(center: .zero)

        let corners: [NSView] = [circle.leftBottomDotView, circle.leftTopDotView,
                                 circle.rightTopDotView, circle.rightBottomDotView]
        XCTAssertTrue(corners.allSatisfy { $0.superview === circle.resizeView })
        XCTAssertNil(circle.leftCenterDotView.superview)
        XCTAssertEqual(circle.resizeView.subviews.count, 4)
        XCTAssertTrue(circle.wantsLayer)
    }

    func test_actionName_isCircle() {
        XCTAssertEqual(RenderableCircle(center: .zero).actionName, Copy("renderable.type.circle"))
    }

    func test_mouseMoved_radiusIsDistanceFromCenter() {
        let circle = RenderableCircle(center: CGPoint(x: 100, y: 100))

        circle.mouseMoved(to: CGPoint(x: 130, y: 140)) // distance 50

        assertEqual(circle.path.bounds, CGRect(x: 50, y: 50, width: 100, height: 100))
        assertEqual(circle.frame, CGRect(x: 20, y: 20, width: 160, height: 160))
        XCTAssertTrue(circle.intersects(point: CGPoint(x: 100, y: 100)))
        XCTAssertFalse(circle.intersects(point: CGPoint(x: 55, y: 55)))
    }

    func test_stepBadge_ridesTopOfOutlineWhileDraggingAndAfterTranslate() {
        let circle = RenderableCircle(center: CGPoint(x: 100, y: 100))
        circle.stepBadge = RenderableStep(center: CGPoint(x: 100, y: 100), number: 1)

        circle.mouseMoved(to: CGPoint(x: 130, y: 140)) // radius 50
        XCTAssertEqual(circle.stepBadge?.center, CGPoint(x: 100, y: 150))

        circle.translate(by: CGPoint(x: 20, y: -30))
        XCTAssertEqual(circle.stepBadge?.center, CGPoint(x: 120, y: 120))
    }

    func test_resize_movesStepBadgeToTopOfNewOutline() {
        let circle = RenderableCircle(center: CGPoint(x: 100, y: 100))
        circle.stepBadge = RenderableStep(center: CGPoint(x: 100, y: 100), number: 1)

        circle.resize(rect: CGRect(x: 0, y: 0, width: 80, height: 80)) // centre (40, 40), radius 40

        XCTAssertEqual(circle.stepBadge?.center, CGPoint(x: 40, y: 80))
    }

    func test_translate_movesCenterSoLaterDragsStayCentered() {
        let circle = RenderableCircle(center: CGPoint(x: 100, y: 100))
        circle.mouseMoved(to: CGPoint(x: 110, y: 100))

        circle.translate(by: CGPoint(x: 20, y: -30))

        assertEqual(circle.path.bounds, CGRect(x: 110, y: 60, width: 20, height: 20))
        circle.mouseMoved(to: CGPoint(x: 120, y: 90)) // 20 from the moved center (120, 70)
        assertEqual(circle.path.bounds, CGRect(x: 100, y: 50, width: 40, height: 40))
    }

    func test_resize_widerThanTall_usesHalfHeightAsRadius() {
        let circle = RenderableCircle(center: .zero)

        circle.resize(rect: CGRect(x: 0, y: 0, width: 100, height: 60))

        assertEqual(circle.path.bounds, CGRect(x: 20, y: 0, width: 60, height: 60))
        XCTAssertTrue(circle.didUpdateSinceLastRender)
    }

    func test_resize_tallerThanWide_usesHalfWidthAsRadius() {
        let circle = RenderableCircle(center: .zero)

        circle.resize(rect: CGRect(x: 0, y: 0, width: 60, height: 100))

        assertEqual(circle.path.bounds, CGRect(x: 0, y: 20, width: 60, height: 60))
    }

    func test_hiddenResizeView_showing_refreshesFrameFromPath_hiding_leavesFrame() {
        let circle = RenderableCircle(center: CGPoint(x: 100, y: 100))
        circle.mouseMoved(to: CGPoint(x: 150, y: 100))
        circle.frame = .zero

        circle.hiddenResizeView(true)
        XCTAssertEqual(circle.frame, .zero)
        XCTAssertTrue(circle.resizeView.isHidden)

        circle.hiddenResizeView(false)
        assertEqual(circle.frame, CGRect(x: 20, y: 20, width: 160, height: 160))
        XCTAssertFalse(circle.resizeView.isHidden)
    }
}
