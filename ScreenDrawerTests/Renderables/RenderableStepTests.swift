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

final class RenderableStepTests: XCTestCase {
    func test_init_buildsBadgeCenteredOnPoint() {
        let step = RenderableStep(center: CGPoint(x: 50, y: 60), number: 3)

        XCTAssertEqual(step.number, 3)
        XCTAssertEqual(step.path.bounds, CGRect(x: 50 - RenderableStep.Metrics.radius,
                                                y: 60 - RenderableStep.Metrics.radius,
                                                width: RenderableStep.Metrics.radius * 2,
                                                height: RenderableStep.Metrics.radius * 2))
        XCTAssertGreaterThanOrEqual(step.path.elementCount, 2, "must survive the tiny-drawing check on mouse up")
    }

    func test_actionName() {
        XCTAssertEqual(RenderableStep(center: .zero, number: 1).actionName, Copy("renderable.type.step"))
    }

    func test_mouseMoved_movesBadgeToPoint() {
        let step = RenderableStep(center: CGPoint(x: 10, y: 10), number: 1)
        step.mouseMoved(to: CGPoint(x: 100, y: 120))

        XCTAssertEqual(step.center, CGPoint(x: 100, y: 120))
        XCTAssertEqual(step.path.bounds.midX, 100, accuracy: 0.001)
        XCTAssertEqual(step.path.bounds.midY, 120, accuracy: 0.001)
    }

    func test_translate_movesCenterAndPath() {
        let step = RenderableStep(center: CGPoint(x: 10, y: 10), number: 1)
        step.translate(by: CGPoint(x: 5, y: -4))

        XCTAssertEqual(step.center, CGPoint(x: 15, y: 6))
        XCTAssertEqual(step.path.bounds.midX, 15, accuracy: 0.001)
        XCTAssertEqual(step.path.bounds.midY, 6, accuracy: 0.001)
    }

    func test_intersects_insideBadgeOnly() {
        let step = RenderableStep(center: CGPoint(x: 50, y: 50), number: 1)
        XCTAssertTrue(step.intersects(point: CGPoint(x: 55, y: 50)))
        XCTAssertFalse(step.intersects(point: CGPoint(x: 90, y: 50)))
    }

    func test_numberColor_blackOnYellow_whiteOnOthers() {
        let step = RenderableStep(center: .zero, number: 1)
        step.fillColor = .systemYellow
        XCTAssertEqual(step.numberColor, .black)
        step.fillColor = .systemRed
        XCTAssertEqual(step.numberColor, .white)
        step.fillColor = nil
        step.strokeColor = nil
        XCTAssertEqual(step.numberColor, .white)
    }

    func test_render_drawsWithoutCrashing() {
        let image = NSImage(size: NSSize(width: 100, height: 100))
        image.lockFocus()
        let single = RenderableStep(center: CGPoint(x: 30, y: 30), number: 1)
        single.fillColor = .systemBlue
        single.strokeColor = .systemBlue
        single.render()
        let multi = RenderableStep(center: CGPoint(x: 70, y: 70), number: 12)
        multi.fillColor = .systemBlue
        multi.strokeColor = .systemBlue
        multi.render()
        image.unlockFocus()
    }
}
