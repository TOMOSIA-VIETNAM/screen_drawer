//
//  LineTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class LineTests: XCTestCase {

    func test_length_345Triangle_is5() {
        XCTAssertEqual(Math.Line(from: .zero, to: CGPoint(x: 3, y: 4)).length, 5, accuracy: 0.0001)
    }

    func test_length_samePoint_isZero() {
        XCTAssertEqual(Math.Line(from: CGPoint(x: 2, y: 2), to: CGPoint(x: 2, y: 2)).length, 0)
    }

    func test_slope_pointsFromBToA() {
        XCTAssertEqual(Math.Line(from: CGPoint(x: 10, y: 0), to: .zero).slope, 0, accuracy: 0.0001)
        XCTAssertEqual(Math.Line(from: CGPoint(x: 0, y: 10), to: .zero).slope, .pi / 2, accuracy: 0.0001)
        XCTAssertEqual(Math.Line(from: .zero, to: CGPoint(x: 10, y: 0)).slope, .pi, accuracy: 0.0001)
    }

    func test_midpoint_isHalfwayBetweenAAndB() {
        let line = Math.Line(from: CGPoint(x: 2, y: 4), to: CGPoint(x: 6, y: 10))
        assertEqual(line.midpoint, CGPoint(x: 4, y: 7))
    }

    func test_distanceToPoint_measuresToTheNearestPointOfTheSegment() {
        let line = Math.Line(from: .zero, to: CGPoint(x: 10, y: 0))
        XCTAssertEqual(line.distance(to: CGPoint(x: 5, y: 3)), 3, accuracy: 0.0001)   // beside the segment
        XCTAssertEqual(line.distance(to: CGPoint(x: -3, y: 4)), 5, accuracy: 0.0001)  // past end a
        XCTAssertEqual(line.distance(to: CGPoint(x: 13, y: -4)), 5, accuracy: 0.0001) // past end b
    }

    func test_distanceToPoint_zeroLengthSegment_isDistanceToThatPoint() {
        let line = Math.Line(from: CGPoint(x: 1, y: 1), to: CGPoint(x: 1, y: 1))
        XCTAssertEqual(line.distance(to: CGPoint(x: 4, y: 5)), 5, accuracy: 0.0001)
    }

    func test_pointDistanceFromA_movesAlongSlopeFromA() {
        let line = Math.Line(from: CGPoint(x: 10, y: 0), to: .zero)
        assertEqual(line.point(distanceFromA: 5), CGPoint(x: 15, y: 0))
        assertEqual(line.point(distanceFromA: 0), CGPoint(x: 10, y: 0))
    }

    func test_intersectionPoint_crossingSegments_returnsCrossing() throws {
        let a = Math.Line(from: .zero, to: CGPoint(x: 10, y: 10))
        let b = Math.Line(from: CGPoint(x: 0, y: 10), to: CGPoint(x: 10, y: 0))
        assertEqual(try a.intersectionPoint(with: b), CGPoint(x: 5, y: 5))
    }

    func test_intersectionPoint_touchingAtEnd_returnsEndPoint() throws {
        let a = Math.Line(from: .zero, to: CGPoint(x: 10, y: 0))
        let b = Math.Line(from: CGPoint(x: 10, y: -5), to: CGPoint(x: 10, y: 5))
        assertEqual(try a.intersectionPoint(with: b), CGPoint(x: 10, y: 0))
        let c = Math.Line(from: CGPoint(x: 0, y: -5), to: CGPoint(x: 0, y: 5))
        assertEqual(try a.intersectionPoint(with: c), .zero)
    }

    func test_intersectionPoint_parallel_throws() {
        let a = Math.Line(from: .zero, to: CGPoint(x: 10, y: 0))
        let b = Math.Line(from: CGPoint(x: 0, y: 5), to: CGPoint(x: 10, y: 5))
        XCTAssertThrowsError(try a.intersectionPoint(with: b))
    }

    func test_intersectionPoint_crossingOutsideSelf_throws() {
        let a = Math.Line(from: .zero, to: CGPoint(x: 10, y: 0))
        // u > 1: crossing at x = 20
        XCTAssertThrowsError(try a.intersectionPoint(with: Math.Line(from: CGPoint(x: 20, y: -5), to: CGPoint(x: 20, y: 5))))
        // u < 0: crossing at x = -5
        XCTAssertThrowsError(try a.intersectionPoint(with: Math.Line(from: CGPoint(x: -5, y: -5), to: CGPoint(x: -5, y: 5))))
    }

    func test_intersectionPoint_crossingOutsideOther_throws() {
        let a = Math.Line(from: .zero, to: CGPoint(x: 10, y: 0))
        // v > 1: other segment ends before reaching y = 0
        XCTAssertThrowsError(try a.intersectionPoint(with: Math.Line(from: CGPoint(x: 5, y: 10), to: CGPoint(x: 5, y: 2))))
        // v < 0: other segment starts after y = 0
        XCTAssertThrowsError(try a.intersectionPoint(with: Math.Line(from: CGPoint(x: 5, y: 2), to: CGPoint(x: 5, y: 10))))
    }
}
