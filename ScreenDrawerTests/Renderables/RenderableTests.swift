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

final class RenderableTests: XCTestCase {

    // MARK: - Helpers

    /// A plain `Renderable` around a 100x40 rect at (50, 60).
    private func makeRenderable() -> Renderable {
        Renderable(path: NSBezierPath(rect: CGRect(x: 50, y: 60, width: 100, height: 40)))
    }

    /// A rectangle drawn from (100, 100) to (300, 250) with its resize handles shown:
    /// frame (70, 70, 260, 210), resize view (10, 10, 240, 190).
    private func makeResizableRect() -> RenderableRect {
        let rect = RenderableRect(origin: CGPoint(x: 100, y: 100))
        rect.mouseMoved(to: CGPoint(x: 300, y: 250))
        rect.hiddenResizeView(false)
        return rect
    }

    /// Drags the resize view of `renderable`: begins at `location` (in resize-view coordinates),
    /// moves by `translation`, then ends.
    private func dragResize(_ renderable: Renderable, from location: CGPoint, by translation: CGPoint) {
        let gesture = CFakePanGesture()
        let action = renderable.resizePanGesture.action!
        gesture.cSend(.began, to: renderable, action: action, location: location)
        gesture.cSend(.changed, to: renderable, action: action, translation: translation)
        gesture.cSend(.ended, to: renderable, action: action)
    }

    private func dashedBorderCount(_ view: NSView) -> Int {
        view.layer?.sublayers?.filter { $0.name == "DashedBorder" }.count ?? 0
    }

    // MARK: - init / setup

    func test_init_keepsPathAndHidesResizeHandles() {
        let path = NSBezierPath(rect: CGRect(x: 1, y: 2, width: 3, height: 4))
        let renderable = Renderable(path: path)

        XCTAssertTrue(renderable.path === path)
        XCTAssertEqual(renderable.frame, .zero)
        XCTAssertEqual(renderable.strokeColor, .white)
        XCTAssertNil(renderable.fillColor)
        XCTAssertEqual(renderable.lineWidth, 3)
        XCTAssertFalse(renderable.isModified)
        XCTAssertFalse(renderable.didUpdateSinceLastRender)
        XCTAssertTrue(renderable.autoRespondsToFill)
        XCTAssertTrue(renderable.wantsLayer)
        XCTAssertTrue(renderable.resizeView.superview === renderable)
        XCTAssertTrue(renderable.resizeView.isHidden)
        XCTAssertFalse(renderable.resizePanGesture.isEnabled)
        XCTAssertTrue(renderable.resizePanGesture.view === renderable.resizeView)
        XCTAssertTrue(renderable.resizePanGesture.target === renderable)
    }

    func test_hiddenResizeView_false_showsHandlesAndEnablesGesture_true_hidesThem() {
        let renderable = makeRenderable()

        renderable.hiddenResizeView(false)
        XCTAssertFalse(renderable.resizeView.isHidden)
        XCTAssertTrue(renderable.resizePanGesture.isEnabled)

        renderable.hiddenResizeView(true)
        XCTAssertTrue(renderable.resizeView.isHidden)
        XCTAssertFalse(renderable.resizePanGesture.isEnabled)
    }

    // MARK: - mouseMoved / translate / resize

    func test_mouseMoved_framesPathWithPaddingAndInsetsResizeView() {
        let renderable = makeRenderable()

        renderable.mouseMoved(to: CGPoint(x: 999, y: 999))

        assertEqual(renderable.frame, CGRect(x: 20, y: 30, width: 160, height: 100))
        assertEqual(renderable.resizeView.frame, CGRect(x: 10, y: 10, width: 140, height: 80))
        XCTAssertTrue(renderable.didUpdateSinceLastRender)
    }

    func test_translate_movesPathAndFrameOrigin() {
        let renderable = makeRenderable()
        renderable.mouseMoved(to: .zero)

        renderable.translate(by: CGPoint(x: 5, y: -10))

        assertEqual(renderable.path.bounds, CGRect(x: 55, y: 50, width: 100, height: 40))
        assertEqual(renderable.frame, CGRect(x: 25, y: 20, width: 160, height: 100))
        XCTAssertTrue(renderable.didUpdateSinceLastRender)
    }

    func test_translate_movesAttachedStepBadge() {
        let renderable = makeRenderable()
        renderable.stepBadge = RenderableStep(center: CGPoint(x: 10, y: 20), number: 1)

        renderable.translate(by: CGPoint(x: 5, y: -10))

        XCTAssertEqual(renderable.stepBadge?.center, CGPoint(x: 15, y: 10))
    }

    func test_resize_marksUpdatedWithoutChangingPath() {
        let renderable = makeRenderable()

        renderable.resize(rect: CGRect(x: 0, y: 0, width: 10, height: 10))

        XCTAssertTrue(renderable.didUpdateSinceLastRender)
        assertEqual(renderable.path.bounds, CGRect(x: 50, y: 60, width: 100, height: 40))
    }

    func test_pathToRender_isThePath() {
        let renderable = makeRenderable()
        XCTAssertTrue(renderable.pathToRender() === renderable.path)
    }

    func test_intersects_insideAndOutsidePath() {
        let renderable = makeRenderable()
        XCTAssertTrue(renderable.intersects(point: CGPoint(x: 100, y: 80)))
        XCTAssertFalse(renderable.intersects(point: CGPoint(x: 10, y: 10)))
    }

    // MARK: - render

    func test_render_fillOnly_fillsInsideAndStylesPath() {
        let renderable = Renderable(path: NSBezierPath(rect: CGRect(x: 50, y: 50, width: 100, height: 100)))
        renderable.fillColor = .red
        renderable.strokeColor = nil
        renderable.mouseMoved(to: .zero)

        let bitmap = cRenderBitmap { renderable.render() }

        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 100, y: 100)), 1, accuracy: 0.01)
        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 20, y: 20)), 0, accuracy: 0.01)
        XCTAssertEqual(renderable.path.lineCapStyle, .round)
        XCTAssertEqual(renderable.path.lineJoinStyle, .round)
        XCTAssertEqual(renderable.path.flatness, 0.3, accuracy: 0.0001)
        XCTAssertFalse(renderable.didUpdateSinceLastRender)
    }

    func test_render_strokeOnly_strokesEdgeWithLineWidthButNotInside() {
        let renderable = Renderable(path: NSBezierPath(rect: CGRect(x: 50, y: 50, width: 100, height: 100)))
        renderable.fillColor = nil
        renderable.strokeColor = .red
        renderable.lineWidth = 6

        let bitmap = cRenderBitmap { renderable.render() }

        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 100, y: 100)), 0, accuracy: 0.01)
        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 50, y: 100)), 1, accuracy: 0.01)
        XCTAssertEqual(renderable.path.lineWidth, 6)
    }

    func test_render_noColors_drawsNothing() {
        let renderable = Renderable(path: NSBezierPath(rect: CGRect(x: 50, y: 50, width: 100, height: 100)))
        renderable.fillColor = nil
        renderable.strokeColor = nil

        let bitmap = cRenderBitmap { renderable.render() }

        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 100, y: 100)), 0, accuracy: 0.01)
        XCTAssertEqual(cAlpha(bitmap, at: CGPoint(x: 50, y: 100)), 0, accuracy: 0.01)
    }

    // MARK: - layout

    func test_layout_placesDotsAtResizeViewEdgesAndAddsOneDashedBorder() {
        let renderable = makeRenderable()
        renderable.mouseMoved(to: .zero) // resize view (10, 10, 140, 80)

        renderable.layout()
        renderable.layout()

        assertEqual(renderable.resizeView.frame, CGRect(x: 10, y: 10, width: 140, height: 80))
        XCTAssertEqual(dashedBorderCount(renderable.resizeView), 1)
        assertEqual(renderable.leftBottomDotView.frame.origin, CGPoint(x: 0, y: 0))
        assertEqual(renderable.leftCenterDotView.frame.origin, CGPoint(x: 0, y: 40))
        assertEqual(renderable.leftTopDotView.frame.origin, CGPoint(x: 0, y: 70))
        assertEqual(renderable.bottomCenterDotView.frame.origin, CGPoint(x: 70, y: 0))
        assertEqual(renderable.topCenterDotView.frame.origin, CGPoint(x: 70, y: 70))
        assertEqual(renderable.rightTopDotView.frame.origin, CGPoint(x: 130, y: 70))
        assertEqual(renderable.rightCenterDotView.frame.origin, CGPoint(x: 130, y: 40))
        assertEqual(renderable.rightBottomDotView.frame.origin, CGPoint(x: 130, y: 0))
    }

    func test_updateNewFrame_setsResizeViewFrame() {
        let renderable = makeRenderable()
        renderable.updateNewFrame(CGRect(x: 1, y: 2, width: 3, height: 4))
        assertEqual(renderable.resizeView.frame, CGRect(x: 1, y: 2, width: 3, height: 4))
    }

    // MARK: - getResizeType / midPoint

    func test_getResizeType_eachZoneOfResizeView() {
        let rect = makeResizableRect() // resize view bounds 240 x 190, sensitive area 10

        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 5, y: 5)), .topLeft)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 235, y: 5)), .topRight)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 100, y: 5)), .top)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 5, y: 185)), .bottomLeft)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 235, y: 185)), .bottomRight)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 100, y: 185)), .bottom)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 5, y: 100)), .left)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 235, y: 100)), .right)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 100, y: 100)), .none)
    }

    func test_getResizeType_exactlyAtSensitiveEdge_isNotAHandle() {
        let rect = makeResizableRect()
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 10, y: 10)), .none)
        XCTAssertEqual(rect.getResizeType(at: CGPoint(x: 230, y: 180)), .none)
    }

    func test_midPoint_isHalfwayBetweenPoints() {
        let renderable = makeRenderable()
        assertEqual(renderable.midPoint(p0: CGPoint(x: -2, y: 4), p1: CGPoint(x: 6, y: 10)), CGPoint(x: 2, y: 7))
    }

    // MARK: - resize pan gesture

    func test_resizeGesture_changed_resizesFrameAndResizeView() {
        let rect = makeResizableRect()
        let gesture = CFakePanGesture()
        let action = rect.resizePanGesture.action!

        gesture.cSend(.began, to: rect, action: action, location: CGPoint(x: 235, y: 100))
        gesture.cSend(.changed, to: rect, action: action, translation: CGPoint(x: 40, y: 0))

        assertEqual(rect.frame, CGRect(x: 70, y: 70, width: 300, height: 210))
        assertEqual(rect.resizeView.frame, CGRect(x: 10, y: 10, width: 280, height: 190))
    }

    func test_resizeGesture_right_widensShape() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 235, y: 100), by: CGPoint(x: 40, y: 0))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 100, width: 240, height: 150))
        assertEqual(rect.resizeFrame, CGRect(x: 10, y: 10, width: 280, height: 190))
    }

    func test_resizeGesture_left_movesLeftEdge() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 5, y: 100), by: CGPoint(x: -20, y: 0))
        assertEqual(rect.path.bounds, CGRect(x: 80, y: 100, width: 220, height: 150))
    }

    func test_resizeGesture_top_movesLowerEdge() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 100, y: 5), by: CGPoint(x: 0, y: 20))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 120, width: 200, height: 130))
    }

    func test_resizeGesture_bottom_growsHeight() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 100, y: 185), by: CGPoint(x: 0, y: 20))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 100, width: 200, height: 170))
    }

    func test_resizeGesture_topLeft() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 5, y: 5), by: CGPoint(x: 20, y: 20))
        assertEqual(rect.path.bounds, CGRect(x: 120, y: 120, width: 180, height: 130))
    }

    func test_resizeGesture_topRight() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 235, y: 5), by: CGPoint(x: 20, y: 20))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 120, width: 220, height: 130))
    }

    func test_resizeGesture_bottomLeft() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 5, y: 185), by: CGPoint(x: 20, y: 20))
        assertEqual(rect.path.bounds, CGRect(x: 120, y: 100, width: 180, height: 170))
    }

    func test_resizeGesture_bottomRight() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 235, y: 185), by: CGPoint(x: 20, y: 20))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 100, width: 220, height: 170))
    }

    func test_resizeGesture_neverShrinksBelowMinimumSize() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 235, y: 100), by: CGPoint(x: -500, y: 0))
        // Resize view clamped to 50 wide -> shape 50 - 2 * (30 - 10) = 10 wide
        assertEqual(rect.resizeFrame, CGRect(x: 10, y: 10, width: 50, height: 190))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 100, width: 10, height: 150))
    }

    func test_resizeGesture_insideHandles_doesNotResize() {
        let rect = makeResizableRect()
        dragResize(rect, from: CGPoint(x: 100, y: 100), by: CGPoint(x: 40, y: 40))
        assertEqual(rect.frame, CGRect(x: 70, y: 70, width: 260, height: 210))
        assertEqual(rect.path.bounds, CGRect(x: 100, y: 100, width: 200, height: 150))
    }

    func test_resizeGesture_cancelled_resetsResizeType() {
        let rect = makeResizableRect()
        let gesture = CFakePanGesture()
        let action = rect.resizePanGesture.action!

        gesture.cSend(.began, to: rect, action: action, location: CGPoint(x: 235, y: 100))
        gesture.cSend(.cancelled, to: rect, action: action)
        gesture.cSend(.changed, to: rect, action: action, translation: CGPoint(x: 40, y: 0))

        assertEqual(rect.frame, CGRect(x: 70, y: 70, width: 260, height: 210))
    }

    func test_resizeGesture_circle_keepsItRound() {
        let circle = RenderableCircle(center: CGPoint(x: 200, y: 200))
        circle.mouseMoved(to: CGPoint(x: 250, y: 200)) // frame (120, 120, 160, 160)
        circle.hiddenResizeView(false)
        let gesture = CFakePanGesture()
        let action = circle.resizePanGesture.action!

        gesture.cSend(.began, to: circle, action: action, location: CGPoint(x: 135, y: 70))
        gesture.cSend(.changed, to: circle, action: action, translation: CGPoint(x: 40, y: 0))
        assertEqual(circle.frame, CGRect(x: 120, y: 120, width: 200, height: 200))

        gesture.cSend(.ended, to: circle, action: action)
        assertEqual(circle.path.bounds, CGRect(x: 150, y: 150, width: 140, height: 140))
    }
}
