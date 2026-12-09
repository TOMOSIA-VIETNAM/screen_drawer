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

final class CircleTests: XCTestCase {

    private let circle = Math.Circle(center: CGPoint(x: 10, y: 20), radius: 5)

    func test_pointAngle_zeroIsTop_quarterIsRight() {
        assertEqual(circle.point(angle: 0), CGPoint(x: 10, y: 25))
        assertEqual(circle.point(angle: .pi / 2), CGPoint(x: 15, y: 20))
    }

    func test_points_fourEvenlySpacedStartingAtOffset() {
        let points = circle.points(count: 4, offset: 0)
        XCTAssertEqual(points.count, 4)
        assertEqual(points[0], CGPoint(x: 15, y: 20))
        assertEqual(points[1], CGPoint(x: 10, y: 25))
        assertEqual(points[2], CGPoint(x: 5, y: 20))
        assertEqual(points[3], CGPoint(x: 10, y: 15))
    }

    func test_points_offsetRotatesStart() {
        assertEqual(circle.points(count: 1, offset: .pi).first!, CGPoint(x: 5, y: 20))
    }

    func test_points_zeroCount_isEmpty() {
        XCTAssertTrue(circle.points(count: 0, offset: 0).isEmpty)
    }

    func test_frame_isBoundingSquare() {
        assertEqual(circle.frame, CGRect(x: 5, y: 15, width: 10, height: 10))
    }
}
