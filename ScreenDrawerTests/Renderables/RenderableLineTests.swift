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

final class RenderableLineTests: XCTestCase {

    // MARK: - Helpers

    /// An arrow from (0, 100) moved right in steps of 10 up to (100, 100).
    private func makeHorizontalArrow() -> RenderableLine {
        let arrow = RenderableLine(origin: CGPoint(x: 0, y: 100), isArrow: true)
        stride(from: 10, through: 100, by: 10).forEach { arrow.mouseMoved(to: CGPoint(x: CGFloat($0), y: 100)) }
        return arrow
    }

    private func arrowHeadPoints(_ line: RenderableLine) -> [CGPoint] {
        cElementPoints(line.arrowHead).map { $0.1 }
    }

    /// Expected arrow head base points for an arrow pointing right with its tip at `tip`.
    private func rightPointingHead(tip: CGPoint) -> (left: CGPoint, right: CGPoint) {
        let radius = RenderableLine.Metrics.arrowRadius
        return (CGPoint(x: tip.x + radius * sin(-0.35 * .pi), y: tip.y + radius * cos(-0.35 * .pi)),
                CGPoint(x: tip.x + radius * sin(-0.65 * .pi), y: tip.y + radius * cos(-0.65 * .pi)))
    }

    // MARK: - init / actionName

    func test_init_startsPathAtOrigin() {
        let line = RenderableLine(origin: CGPoint(x: 3, y: 4), isArrow: false)

        XCTAssertFalse(line.isArrow)
        XCTAssertEqual(line.interpolationPoints, [CGPoint(x: 3, y: 4)])
        XCTAssertEqual(line.path.elementCount, 1)
        assertEqual(line.path.currentPoint, CGPoint(x: 3, y: 4))
        XCTAssertFalse(line.autoRespondsToFill)
        XCTAssertEqual(line.arrowHead.elementCount, 0)
    }

    func test_actionName_arrowAndLine() {
        XCTAssertEqual(RenderableLine(origin: .zero, isArrow: true).actionName, Copy("renderable.type.arrow"))
        XCTAssertEqual(RenderableLine(origin: .zero, isArrow: false).actionName, Copy("renderable.type.line"))
    }

    func test_actionName_highlighter() {
        XCTAssertEqual(RenderableLine(origin: .zero, isArrow: false, isHighlighter: true).actionName, Copy("renderable.type.highlighter"))
    }

    func test_render_arrowWithStepBadge_headKeepsTheArrowColor() throws {
        let arrow = makeHorizontalArrow()   // (0, 100) to (100, 100)
        arrow.strokeColor = .red
        arrow.fillColor = .red
        arrow.lineWidth = 3
        arrow.stepBadge = {
            let badge = RenderableStep(center: CGPoint(x: 0, y: 100), number: 1)
            badge.fillColor = .red
            badge.strokeColor = .red
            return badge
        }()

        let rep = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 140, pixelsHigh: 200, bitsPerSample: 8,
                                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        arrow.render()
        NSGraphicsContext.restoreGraphicsState()

        // Just behind the tip, inside the filled head; rows run top to bottom
        let pixel = try XCTUnwrap(rep.colorAt(x: 92, y: 99)?.usingColorSpace(.deviceRGB))
        XCTAssertEqual(pixel.alphaComponent, 1, accuracy: 0.01)
        XCTAssertEqual(pixel.redComponent, 1, accuracy: 0.05, "the badge's white digit must not recolour the arrow head")
        XCTAssertEqual(pixel.greenComponent, 0, accuracy: 0.05)
    }

    // MARK: - mouseMoved

    func test_mouseMoved_arrow_addsStraightSegment() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)

        arrow.mouseMoved(to: CGPoint(x: 10, y: 20))
        arrow.mouseMoved(to: CGPoint(x: 30, y: 5))

        let elements = cElementPoints(arrow.path)
        XCTAssertEqual(elements.map { $0.0 }, [.moveTo, .lineTo, .lineTo])
        XCTAssertEqual(elements.map { $0.1 }, [.zero, CGPoint(x: 10, y: 20), CGPoint(x: 30, y: 5)])
        XCTAssertEqual(arrow.interpolationPoints, [.zero, CGPoint(x: 10, y: 20), CGPoint(x: 30, y: 5)])
        XCTAssertTrue(arrow.didUpdateSinceLastRender)
    }

    func test_mouseMoved_line_rebuildsSmoothCurveThroughAllPoints() {
        let line = RenderableLine(origin: .zero, isArrow: false)

        line.mouseMoved(to: CGPoint(x: 10, y: 20))
        line.mouseMoved(to: CGPoint(x: 30, y: 5))

        XCTAssertEqual(line.interpolationPoints, [.zero, CGPoint(x: 10, y: 20), CGPoint(x: 30, y: 5)])
        let elements = cElementPoints(line.path)
        XCTAssertEqual(elements.map { $0.0 }, [.moveTo, .curveTo, .curveTo])
        XCTAssertEqual(elements.map { $0.1 }, [.zero, CGPoint(x: 10, y: 20), CGPoint(x: 30, y: 5)])
    }

    func test_mouseMoved_frameEnclosesEveryDrawnPoint() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)

        arrow.mouseMoved(to: CGPoint(x: 100, y: 50))

        XCTAssertTrue(arrow.frame.contains(CGPoint(x: 100, y: 50)))
    }

    // MARK: - pathToRender

    func test_pathToRender_notModified_isThePath() {
        let arrow = makeHorizontalArrow()
        XCTAssertTrue(arrow.pathToRender() === arrow.path)
    }

    func test_pathToRender_modifiedArrow_isSingleStraightSegment() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        arrow.mouseMoved(to: CGPoint(x: 10, y: 30))
        arrow.mouseMoved(to: CGPoint(x: 50, y: 40))
        arrow.isModified = true

        let straight = arrow.pathToRender()

        XCTAssertFalse(straight === arrow.path)
        let elements = cElementPoints(straight)
        XCTAssertEqual(elements.map { $0.0 }, [.moveTo, .lineTo])
        XCTAssertEqual(elements.map { $0.1 }, [.zero, CGPoint(x: 50, y: 40)])
    }

    func test_pathToRender_modifiedArrow_startsAtMouseDownOrigin() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        arrow.mouseMoved(to: CGPoint(x: 10, y: 30))
        arrow.mouseMoved(to: CGPoint(x: 50, y: 40))
        arrow.isModified = true

        let points = cElementPoints(arrow.pathToRender()).map { "\($0.1)" }

        XCTAssertTrue(points.contains("\(CGPoint.zero)"))
    }

    func test_pathToRender_modifiedWithoutLineSegments_fallsBackToPath() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        arrow.isModified = true
        XCTAssertTrue(arrow.pathToRender() === arrow.path)
    }

    func test_pathToRender_modifiedLine_isStraight() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        line.mouseMoved(to: CGPoint(x: 10, y: 30))
        line.mouseMoved(to: CGPoint(x: 50, y: 40))
        line.isModified = true

        let elements = cElementPoints(line.pathToRender())
        XCTAssertEqual(elements.map { $0.0 }, [.moveTo, .lineTo])
        XCTAssertEqual(elements.map { $0.1 }, [.zero, CGPoint(x: 50, y: 40)])
    }

    // MARK: - intersects

    func test_intersects_onlyOrigin_isFalse() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        XCTAssertFalse(arrow.intersects(point: .zero))
    }

    func test_intersects_firstSegmentFromOrigin_isHit() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        arrow.mouseMoved(to: CGPoint(x: 10, y: 0))
        XCTAssertTrue(arrow.intersects(point: CGPoint(x: 5, y: 0)))
    }

    func test_intersects_pointOnSegment_isTrue_farPoint_isFalse() {
        let arrow = makeHorizontalArrow()
        XCTAssertTrue(arrow.intersects(point: CGPoint(x: 55, y: 100)))
        XCTAssertTrue(arrow.intersects(point: CGPoint(x: 55, y: 101)))
        XCTAssertFalse(arrow.intersects(point: CGPoint(x: 55, y: 120)))
    }

    func test_intersects_modified_usesOnlyStraightChord() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        arrow.mouseMoved(to: CGPoint(x: 10, y: 0))
        arrow.mouseMoved(to: CGPoint(x: 50, y: 40))
        arrow.mouseMoved(to: CGPoint(x: 90, y: 0))
        arrow.isModified = true

        XCTAssertTrue(arrow.intersects(point: CGPoint(x: 50, y: 0)))   // on the chord (0,0)-(90,0)
        XCTAssertTrue(arrow.intersects(point: CGPoint(x: 50, y: 5)))   // a few points off the chord
        XCTAssertFalse(arrow.intersects(point: CGPoint(x: 50, y: 40))) // a drawn vertex off the chord
    }

    func test_intersects_shortStraightLine_isGrabbableAlongItsWholeLength() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        line.mouseMoved(to: CGPoint(x: 50, y: 0))
        line.isModified = true

        XCTAssertTrue(line.intersects(point: CGPoint(x: 5, y: 7)))
        XCTAssertTrue(line.intersects(point: CGPoint(x: 25, y: -7)))
        XCTAssertTrue(line.intersects(point: CGPoint(x: 55, y: 0)))   // just past the end cap
        XCTAssertFalse(line.intersects(point: CGPoint(x: 25, y: 10)))
        XCTAssertFalse(line.intersects(point: CGPoint(x: 60, y: 0)))
    }

    func test_intersects_thickLine_widensWithTheStroke() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        line.mouseMoved(to: CGPoint(x: 100, y: 0))
        line.lineWidth = 30

        XCTAssertTrue(line.intersects(point: CGPoint(x: 50, y: 18)))
        XCTAssertFalse(line.intersects(point: CGPoint(x: 50, y: 20)))
    }

    func test_intersects_renderedArrowHead_isHit() {
        let arrow = makeHorizontalArrow()
        let besideHead = CGPoint(x: 90, y: 114) // 14 points from the shaft, inside the head's wings
        XCTAssertFalse(arrow.intersects(point: besideHead), "no head before the first render")

        _ = cRenderBitmap { arrow.render() }

        XCTAssertTrue(arrow.intersects(point: besideHead))
        XCTAssertFalse(arrow.intersects(point: CGPoint(x: 50, y: 114)))
    }

    func test_intersects_lineDrawnWithoutShift_hitsItsStroke() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        line.mouseMoved(to: CGPoint(x: 50, y: 0))
        line.mouseMoved(to: CGPoint(x: 100, y: 0))

        XCTAssertTrue(line.intersects(point: CGPoint(x: 75, y: 0)))
        XCTAssertFalse(line.intersects(point: CGPoint(x: 75, y: 20)))
    }

    // MARK: - translate

    func test_translate_movesDrawnPointsSoHitTestingAndShiftFollow() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        line.mouseMoved(to: CGPoint(x: 50, y: 0))
        line.mouseMoved(to: CGPoint(x: 100, y: 0))

        line.translate(by: CGPoint(x: 10, y: 20))

        XCTAssertEqual(line.interpolationPoints, [CGPoint(x: 10, y: 20), CGPoint(x: 60, y: 20), CGPoint(x: 110, y: 20)])
        XCTAssertTrue(line.intersects(point: CGPoint(x: 85, y: 20)))
        XCTAssertFalse(line.intersects(point: CGPoint(x: 75, y: 0)))
        line.isModified = true
        XCTAssertEqual(cElementPoints(line.pathToRender()).map { $0.1 }, [CGPoint(x: 10, y: 20), CGPoint(x: 110, y: 20)])
    }

    func test_mouseMoved_afterTranslate_continuesFromMovedPoints() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        line.mouseMoved(to: CGPoint(x: 50, y: 0))
        line.translate(by: CGPoint(x: 10, y: 10))

        line.mouseMoved(to: CGPoint(x: 100, y: 10))

        let elements = cElementPoints(line.path)
        XCTAssertEqual(elements.map { $0.1 }, [CGPoint(x: 10, y: 10), CGPoint(x: 60, y: 10), CGPoint(x: 100, y: 10)])
    }

    // MARK: - render (arrow head)

    func test_render_arrow_drawsHeadAtTipPointingAlongLine() {
        let arrow = makeHorizontalArrow()
        arrow.fillColor = nil

        _ = cRenderBitmap { arrow.render() }

        let head = rightPointingHead(tip: CGPoint(x: 100, y: 100))
        let points = arrowHeadPoints(arrow)
        XCTAssertEqual(points.count, 3)
        assertEqual(points[0], head.left)
        assertEqual(points[1], CGPoint(x: 100, y: 100))
        assertEqual(points[2], head.right)
        XCTAssertFalse(arrow.didUpdateSinceLastRender)
    }

    func test_render_arrowWithFill_closesAndPaintsHead() {
        let arrow = makeHorizontalArrow()
        arrow.fillColor = .red
        arrow.strokeColor = .red
        arrow.lineWidth = 1

        let bitmap = cRenderBitmap { arrow.render() }

        XCTAssertTrue(cElementPoints(arrow.arrowHead).contains { $0.0 == .closePath }, "\(arrow.arrowHead)")
        XCTAssertEqual(arrow.arrowHead.lineWidth, 1)
        XCTAssertEqual(arrow.arrowHead.lineCapStyle, .round)
        // Inside the filled head triangle, a few points behind the tip
        XCTAssertGreaterThan(cAlpha(bitmap, at: CGPoint(x: 92, y: 103)), 0.5)
    }

    func test_render_modifiedArrow_aimsHeadAlongStraightLine() {
        let arrow = RenderableLine(origin: CGPoint(x: 0, y: 100), isArrow: true)
        // Wobbly path whose first and last drawn points are horizontal
        [CGPoint(x: 10, y: 100), CGPoint(x: 30, y: 140), CGPoint(x: 50, y: 60),
         CGPoint(x: 70, y: 140), CGPoint(x: 90, y: 60), CGPoint(x: 110, y: 100)].forEach { arrow.mouseMoved(to: $0) }
        arrow.isModified = true
        arrow.fillColor = nil

        _ = cRenderBitmap { arrow.render() }

        let head = rightPointingHead(tip: CGPoint(x: 110, y: 100))
        let points = arrowHeadPoints(arrow)
        XCTAssertEqual(points.count, 3)
        assertEqual(points[0], head.left)
        assertEqual(points[2], head.right)
    }

    func test_render_arrowWithOnlyShortMoves_drawsNoHead() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        (1 ... 6).forEach { arrow.mouseMoved(to: CGPoint(x: CGFloat($0), y: 0)) }

        _ = cRenderBitmap { arrow.render() }

        XCTAssertEqual(arrow.arrowHead.elementCount, 0)
    }

    func test_render_arrowWithFewPoints_drawsNoHead() {
        let arrow = RenderableLine(origin: .zero, isArrow: true)
        (1 ... 4).forEach { arrow.mouseMoved(to: CGPoint(x: CGFloat($0) * 30, y: 0)) } // 5 elements

        _ = cRenderBitmap { arrow.render() }

        XCTAssertEqual(arrow.arrowHead.elementCount, 0)
    }

    func test_render_withoutNewMoves_keepsPreviousHead() {
        let arrow = makeHorizontalArrow()
        _ = cRenderBitmap { arrow.render() }
        let firstHead = arrow.arrowHead

        _ = cRenderBitmap { arrow.render() }

        XCTAssertTrue(arrow.arrowHead === firstHead)
    }

    func test_render_line_neverDrawsHeadNorFillsPath() {
        let line = RenderableLine(origin: CGPoint(x: 20, y: 20), isArrow: false)
        [CGPoint(x: 180, y: 20), CGPoint(x: 180, y: 180)].forEach { line.mouseMoved(to: $0) }
        (0 ..< 6).forEach { line.mouseMoved(to: CGPoint(x: 180, y: 180 - CGFloat($0))) }
        line.fillColor = .red
        line.strokeColor = nil

        let bitmap = cRenderBitmap { line.render() }

        XCTAssertEqual(line.arrowHead.elementCount, 0)
        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 150, y: 60)), 0, accuracy: 0.01)
    }
}
