//
//  CircleTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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
