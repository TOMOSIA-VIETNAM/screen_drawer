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

final class NSBezierPathExtensionTests: XCTestCase {

    private let p0 = CGPoint(x: 0, y: 0)
    private let p1 = CGPoint(x: 10, y: 0)
    private let p2 = CGPoint(x: 10, y: 10)
    private let p3 = CGPoint(x: 0, y: 10)

    /// move to p0, then lines to p1, p2, p3
    private func polyline() -> NSBezierPath {
        let path = NSBezierPath()
        path.move(to: p0)
        [p1, p2, p3].forEach(path.line(to:))
        return path
    }

    private func points(ofElement index: Int, in path: NSBezierPath) -> (NSBezierPath.ElementType, [CGPoint]) {
        var points = [CGPoint](repeating: .zero, count: 3)
        let type = path.element(at: index, associatedPoints: &points)
        return (type, points)
    }

    // MARK: lastPoints(upTo:)

    func test_lastPoints_returnsLineEndsNewestFirst_upToCount() {
        let result = polyline().lastPoints(upTo: 2)
        XCTAssertEqual(result.count, 2)
        assertEqual(result[0], p3)
        assertEqual(result[1], p2)
    }

    func test_lastPoints_countLargerThanPath_returnsAllLineEnds() {
        let result = polyline().lastPoints(upTo: 10)
        XCTAssertEqual(result.count, 3)
        zip(result, [p3, p2, p1]).forEach { assertEqual($0, $1) }
    }

    func test_lastPoints_skipsNonLineElements() {
        let path = polyline()
        path.curve(to: CGPoint(x: 5, y: 5), controlPoint1: .zero, controlPoint2: .zero)
        let result = path.lastPoints(upTo: 1)
        XCTAssertEqual(result.count, 1)
        assertEqual(result[0], p3)
    }

    func test_lastPoints_emptyOrMoveOnlyPath_isEmpty() {
        XCTAssertEqual(NSBezierPath().lastPoints(upTo: 3), [])
        let moveOnly = NSBezierPath()
        moveOnly.move(to: p1)
        XCTAssertEqual(moveOnly.lastPoints(upTo: 3), [])
    }

    // MARK: addQuadCurve

    func test_addQuadCurve_convertsToEquivalentCubic() {
        let path = NSBezierPath()
        path.move(to: .zero)
        path.addQuadCurve(to: CGPoint(x: 60, y: 0), controlPoint: CGPoint(x: 30, y: 30))

        XCTAssertEqual(path.elementCount, 2)
        let (type, points) = self.points(ofElement: 1, in: path)
        XCTAssertEqual(type, .curveTo)
        assertEqual(points[0], CGPoint(x: 20, y: 20))
        assertEqual(points[1], CGPoint(x: 40, y: 20))
        assertEqual(points[2], CGPoint(x: 60, y: 0))
    }

    // MARK: cgPath

    func test_cgPath_emptyPath_isEmpty() {
        XCTAssertTrue(NSBezierPath().cgPath.isEmpty)
    }

    func test_cgPath_openPolyline_isClosedAtTheEnd() {
        let elements = bElements(of: polyline().cgPath)
        XCTAssertEqual(elements.map { $0.type }, [.moveToPoint, .addLineToPoint, .addLineToPoint, .addLineToPoint, .closeSubpath])
        assertEqual(elements[0].points[0], p0)
        assertEqual(elements[3].points[0], p3)
    }

    func test_cgPath_curve_keepsControlPoints() {
        let path = NSBezierPath()
        path.move(to: p0)
        path.curve(to: p2, controlPoint1: p1, controlPoint2: p3)
        let elements = bElements(of: path.cgPath)
        XCTAssertEqual(elements.map { $0.type }, [.moveToPoint, .addCurveToPoint, .closeSubpath])
        assertEqual(elements[1].points[0], p1)
        assertEqual(elements[1].points[1], p3)
        assertEqual(elements[1].points[2], p2)
    }

    func test_cgPath_explicitlyClosedPath_isNotClosedTwice() {
        let path = polyline()
        path.close()
        // NSBezierPath adds a moveTo after close(); the explicit close must be the only one
        let types = bElements(of: path.cgPath).map { $0.type }
        XCTAssertEqual(Array(types.prefix(5)), [.moveToPoint, .addLineToPoint, .addLineToPoint, .addLineToPoint, .closeSubpath])
        XCTAssertEqual(types.filter { $0 == .closeSubpath }.count, 1)
    }

    func test_cgPath_moveOnly_isNotClosed() {
        let path = NSBezierPath()
        path.move(to: p1)
        XCTAssertEqual(bElements(of: path.cgPath).map { $0.type }, [.moveToPoint])
    }

    func test_cgPath_rect_hasSameBounds() {
        let rect = CGRect(x: 2, y: 3, width: 40, height: 20)
        assertEqual(NSBezierPath(rect: rect).cgPath.boundingBox, rect)
    }

    func test_cgPath_quadraticElement_isKept() throws {
        guard #available(macOS 14.0, *) else { throw XCTSkip("quadratic elements need macOS 14") }
        let path = NSBezierPath()
        path.move(to: p0)
        path.curve(to: p2, controlPoint: p1)
        let elements = bElements(of: appCGPath(of: path))
        XCTAssertEqual(elements.map { $0.type }, [.moveToPoint, .addQuadCurveToPoint, .closeSubpath])
        assertEqual(elements[1].points[0], p1)
        assertEqual(elements[1].points[1], p2)
    }

    /// The app's `cgPath`; inside `#available(macOS 14)` the name also matches AppKit's own property
    private func appCGPath(of path: NSBezierPath) -> CGPath {
        path.cgPath
    }

    // MARK: interpolatePointsWithHermite

    func test_hermite_noPoints_leavesPathEmpty() {
        let path = NSBezierPath()
        path.interpolatePointsWithHermite(interpolationPoints: [])
        XCTAssertTrue(path.isEmpty)
    }

    func test_hermite_onePoint_onlyMoves() {
        let path = NSBezierPath()
        path.interpolatePointsWithHermite(interpolationPoints: [p1])
        XCTAssertEqual(path.elementCount, 1)
        let (type, points) = self.points(ofElement: 0, in: path)
        XCTAssertEqual(type, .moveTo)
        assertEqual(points[0], p1)
    }

    func test_hermite_threePoints_curvesThroughEachPoint() {
        let path = NSBezierPath()
        path.interpolatePointsWithHermite(interpolationPoints: [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 20, y: 10)])

        XCTAssertEqual(path.elementCount, 3)
        let (first, a) = points(ofElement: 1, in: path)
        XCTAssertEqual(first, .curveTo)
        assertEqual(a[0], CGPoint(x: 5.0 / 3, y: 0))
        assertEqual(a[1], CGPoint(x: 10 - 10.0 / 3, y: -5.0 / 3))
        assertEqual(a[2], CGPoint(x: 10, y: 0))

        let (second, b) = points(ofElement: 2, in: path)
        XCTAssertEqual(second, .curveTo)
        assertEqual(b[0], CGPoint(x: 10 + 10.0 / 3, y: 5.0 / 3))
        assertEqual(b[1], CGPoint(x: 20 - 5.0 / 3, y: 10 - 5.0 / 3))
        assertEqual(b[2], CGPoint(x: 20, y: 10))
    }

    func test_hermite_alphaZero_controlPointsSitOnEnds() {
        let path = NSBezierPath()
        path.interpolatePointsWithHermite(interpolationPoints: [p0, p1], alpha: 0)
        let (_, points) = self.points(ofElement: 1, in: path)
        assertEqual(points[0], p0)
        assertEqual(points[1], p1)
        assertEqual(points[2], p1)
    }
}
