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

final class ScreenshotAreaViewTests: XCTestCase {
    private var sut: ScreenshotAreaView!

    override func setUp() {
        super.setUp()
        sut = ScreenshotAreaView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    private func pan(_ state: NSGestureRecognizer.State, at location: NSPoint = .zero) {
        let gesture = FFakePanGesture()
        gesture.fakeState = state
        gesture.fakeLocation = location
        sut.perform(sut.panGesture.action, with: gesture)
    }

    private func resize(_ state: NSGestureRecognizer.State, at location: NSPoint = .zero, by translation: NSPoint = .zero) {
        let gesture = FFakePanGesture()
        gesture.fakeState = state
        gesture.fakeLocation = location
        gesture.fakeTranslation = translation
        sut.perform(sut.resizePanGesture.action, with: gesture)
    }

    /// Starts a resize drag at `location` inside a 200 x 200 selection at (100, 100) and drags by `translation`.
    private func resizeSelection(grabbing location: NSPoint, by translation: NSPoint) -> CGRect {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        resize(.began, at: location)
        resize(.changed, by: translation)
        return sut.resizeView.frame
    }

    // MARK: - Structure

    private func assertStructure(_ view: ScreenshotAreaView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(view.subviews, [view.backgroundView, view.resizeView, view.areaView], file: file, line: line)
        XCTAssertEqual(view.resizeView.subviews.filter { $0 is DotView }.count, 8, file: file, line: line)
        XCTAssertTrue(view.areaView.gestureRecognizers.contains(view.panGesture), file: file, line: line)
        XCTAssertTrue(view.resizeView.gestureRecognizers.contains(view.resizePanGesture), file: file, line: line)
        XCTAssertTrue(view.panGesture.target === view, file: file, line: line)
        XCTAssertTrue(view.resizePanGesture.target === view, file: file, line: line)
        XCTAssertEqual(view.resizeView.layer?.borderWidth, view.borderWidth + 1, file: file, line: line)
        XCTAssertEqual(view.backgroundView.layer?.backgroundColor, NSColor.black.withAlphaComponent(0.5).cgColor, file: file, line: line)
    }

    func test_initFrame_buildsBackgroundSelectionAndEightHandles() {
        assertStructure(sut)
    }

    func test_initCoder_buildsSameStructure() throws {
        assertStructure(try XCTUnwrap(fDecode(ScreenshotAreaView.self, archiving: NSView())))
    }

    // MARK: - Frames

    func test_updateNewFrame_growsSelectionByHalfBorderOnEachSide() {
        sut.updateNewFrame(CGRect(x: 100, y: 100, width: 200, height: 150))
        let expected = CGRect(x: 95, y: 95, width: 210, height: 160)
        assertEqual(sut.resizeFrame, expected)
        assertEqual(sut.resizeView.frame, expected)
        assertEqual(sut.selectionFrame, expected)
    }

    func test_restoreSelectionFrame_setsFrameAndRequestsLayout() {
        sut.needsLayout = false
        let frame = CGRect(x: 10, y: 20, width: 300, height: 200)
        sut.restore(selectionFrame: frame)
        assertEqual(sut.resizeFrame, frame)
        assertEqual(sut.selectionFrame, frame)
        XCTAssertTrue(sut.needsLayout)
    }

    func test_layout_placesAreaInsideBorderAndCutsHoleInBackground() throws {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 300, height: 200))
        sut.layout()

        assertEqual(sut.backgroundView.frame, sut.frame)
        assertEqual(sut.areaFrame, CGRect(x: 100, y: 100, width: 300, height: 200))
        assertEqual(sut.areaView.frame, CGRect(x: 110, y: 110, width: 280, height: 180))

        let mask = try XCTUnwrap(sut.backgroundView.layer?.mask as? CAShapeLayer)
        let path = try XCTUnwrap(mask.path)
        XCTAssertFalse(path.contains(CGPoint(x: 250, y: 200), using: .evenOdd), "selection is see-through")
        XCTAssertTrue(path.contains(CGPoint(x: 50, y: 50), using: .evenOdd), "outside is dimmed")
    }

    func test_layout_positionsHandlesAtCornersAndEdgeCentres() {
        sut.restore(selectionFrame: CGRect(x: 0, y: 0, width: 300, height: 200))
        sut.layout()
        let origins = sut.resizeView.subviews.compactMap { $0 as? DotView }.map { $0.frame.origin }
        let expected: [CGPoint] = [
            CGPoint(x: 0, y: 0),        // left bottom
            CGPoint(x: 0, y: 100),      // left centre
            CGPoint(x: 0, y: 190),      // left top
            CGPoint(x: 150, y: 0),      // bottom centre
            CGPoint(x: 150, y: 190),    // top centre
            CGPoint(x: 290, y: 190),    // right top
            CGPoint(x: 290, y: 100),    // right centre
            CGPoint(x: 290, y: 0),      // right bottom
        ]
        XCTAssertEqual(origins.count, expected.count)
        zip(origins, expected).forEach { assertEqual($0, $1) }
    }

    func test_layout_repeated_keepsSingleDashedBorderAndOtherLayers() {
        let other = CALayer()
        sut.resizeView.layer?.addSublayer(other)
        sut.restore(selectionFrame: CGRect(x: 0, y: 0, width: 300, height: 200))
        sut.layout()
        sut.layout()
        let sublayers = sut.resizeView.layer?.sublayers ?? []
        XCTAssertEqual(sublayers.filter { $0 is CAShapeLayer }.count, 1)
        XCTAssertTrue(sublayers.contains(other))
    }

    // MARK: - Gestures

    func test_disableGesture_togglesBothGesturesAndCursorChanges() {
        sut.disableGesture(true)
        XCTAssertFalse(sut.panGesture.isEnabled)
        XCTAssertFalse(sut.resizePanGesture.isEnabled)
        XCTAssertFalse(sut.resizeView.canChangeCursor)

        sut.disableGesture(false)
        XCTAssertTrue(sut.panGesture.isEnabled)
        XCTAssertTrue(sut.resizePanGesture.isEnabled)
        XCTAssertTrue(sut.resizeView.canChangeCursor)
    }

    func test_panGesture_movesSelectionByDragDistance() {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        sut.layout()

        pan(.began, at: NSPoint(x: 10, y: 10))
        pan(.changed, at: NSPoint(x: 30, y: 25))
        pan(.changed, at: NSPoint(x: 40, y: 25))

        assertEqual(sut.resizeView.frame.origin, CGPoint(x: 130, y: 115))
        assertEqual(sut.resizeFrame.origin, CGPoint(x: 130, y: 115))
        assertEqual(sut.areaFrame.origin, CGPoint(x: 130, y: 115))
    }

    func test_panGesture_keepsAreaViewInsetInsideBorder() {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        sut.layout()
        XCTAssertEqual(sut.areaView.frame.origin, CGPoint(x: 110, y: 110))

        pan(.began, at: NSPoint(x: 10, y: 10))
        pan(.changed, at: NSPoint(x: 40, y: 25))

        assertEqual(sut.areaView.frame.origin, CGPoint(x: 140, y: 125))
        XCTAssertEqual(sut.areaView.frame.size, CGSize(width: 180, height: 180))
    }

    func test_panGesture_otherStates_doNothing() {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        var changes = 0
        sut.selectionChanged.value(self) { changes += 1 }
        pan(.began, at: NSPoint(x: 10, y: 10))
        pan(.cancelled, at: NSPoint(x: 90, y: 90))
        pan(.ended, at: NSPoint(x: 90, y: 90))
        assertEqual(sut.resizeView.frame.origin, CGPoint(x: 100, y: 100))
        XCTAssertEqual(changes, 1, "only the end of the drag is announced")
    }

    func test_resize_eachEdgeAndCorner() {
        let cases: [(grab: NSPoint, expected: CGRect)] = [
            (NSPoint(x: 100, y: 5), CGRect(x: 100, y: 130, width: 200, height: 170)),     // top (y = 0 edge)
            (NSPoint(x: 100, y: 195), CGRect(x: 100, y: 100, width: 200, height: 230)),   // bottom
            (NSPoint(x: 5, y: 100), CGRect(x: 130, y: 100, width: 170, height: 200)),     // left
            (NSPoint(x: 195, y: 100), CGRect(x: 100, y: 100, width: 230, height: 200)),   // right
            (NSPoint(x: 5, y: 5), CGRect(x: 130, y: 130, width: 170, height: 170)),       // top left
            (NSPoint(x: 195, y: 5), CGRect(x: 100, y: 130, width: 230, height: 170)),     // top right
            (NSPoint(x: 5, y: 195), CGRect(x: 130, y: 100, width: 170, height: 230)),     // bottom left
            (NSPoint(x: 195, y: 195), CGRect(x: 100, y: 100, width: 230, height: 230)),   // bottom right
            (NSPoint(x: 100, y: 100), CGRect(x: 100, y: 100, width: 200, height: 200)),   // middle: no resize
        ]
        for (grab, expected) in cases {
            assertEqual(resizeSelection(grabbing: grab, by: NSPoint(x: 30, y: 30)), expected)
        }
    }

    func test_resize_movesAreaHandlesAndHoleWithTheBorder() {
        let frame = resizeSelection(grabbing: NSPoint(x: 195, y: 195), by: NSPoint(x: 30, y: 30))

        assertEqual(sut.areaFrame, frame)
        assertEqual(sut.areaView.frame, frame.insetBy(dx: sut.borderWidth, dy: sut.borderWidth))
    }

    func test_resize_neverShrinksBelowFiftyPoints() {
        assertEqual(resizeSelection(grabbing: NSPoint(x: 5, y: 5), by: NSPoint(x: 500, y: 500)),
                    CGRect(x: 250, y: 250, width: 50, height: 50))
        assertEqual(resizeSelection(grabbing: NSPoint(x: 195, y: 195), by: NSPoint(x: -500, y: -500)),
                    CGRect(x: 100, y: 100, width: 50, height: 50))
    }

    func test_resize_ended_keepsNewFrameAsBaseForNextDrag() {
        _ = resizeSelection(grabbing: NSPoint(x: 195, y: 100), by: NSPoint(x: 30, y: 0))
        resize(.ended)
        assertEqual(sut.resizeFrame, CGRect(x: 100, y: 100, width: 230, height: 200))
    }

    func test_resize_cancelled_stopsResizing() {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        resize(.began, at: NSPoint(x: 195, y: 100))
        resize(.cancelled)
        resize(.changed, by: NSPoint(x: 30, y: 0))
        assertEqual(sut.resizeView.frame, CGRect(x: 100, y: 100, width: 200, height: 200))
    }

    func test_moveOrResizeEnded_announcesSelectionChange() {
        var changes = 0
        sut.selectionChanged.value(self) { changes += 1 }
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))

        pan(.began, at: NSPoint(x: 10, y: 10))
        pan(.changed, at: NSPoint(x: 20, y: 20))
        XCTAssertEqual(changes, 0, "only once the drag ends")
        pan(.ended, at: NSPoint(x: 20, y: 20))
        XCTAssertEqual(changes, 1)

        resize(.began, at: NSPoint(x: 195, y: 100))
        resize(.ended)
        XCTAssertEqual(changes, 2)
    }

    func test_captureFrame_isTheHoleInTheBackground() throws {
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        sut.layout()

        assertEqual(sut.captureFrame, CGRect(x: 105, y: 105, width: 190, height: 190))
        let mask = try XCTUnwrap(sut.backgroundView.layer?.mask as? CAShapeLayer)
        XCTAssertTrue(mask.path?.contains(CGPoint(x: 103, y: 200), using: .evenOdd) == true, "dimmed outside the hole")
        XCTAssertFalse(mask.path?.contains(CGPoint(x: 107, y: 200), using: .evenOdd) == true, "bright inside the hole")
    }

    func test_isEditing_followsGestures_andStartsOff() {
        XCTAssertFalse(sut.isEditing, "a new area is ready to draw in")
        sut.disableGesture(false)
        XCTAssertTrue(sut.isEditing)
    }

    func test_areaContains_onlyPointsInsideTheHole() {
        let window = NSWindow(contentRect: sut.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView?.addSubview(sut)
        sut.restore(selectionFrame: CGRect(x: 100, y: 100, width: 200, height: 200))
        sut.layout()

        XCTAssertTrue(sut.areaContains(windowPoint: NSPoint(x: 200, y: 200)))
        XCTAssertTrue(sut.areaContains(windowPoint: NSPoint(x: 106, y: 200)), "the whole bright hole counts")
        XCTAssertFalse(sut.areaContains(windowPoint: NSPoint(x: 102, y: 200)), "on the outer resize border")
        XCTAssertFalse(sut.areaContains(windowPoint: NSPoint(x: 50, y: 50)))
    }

    func test_getResizeType_mapsBorderZones() {
        sut.resizeView.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        let cases: [(NSPoint, ResizeType)] = [
            (NSPoint(x: 5, y: 5), .topLeft),
            (NSPoint(x: 195, y: 5), .topRight),
            (NSPoint(x: 100, y: 5), .top),
            (NSPoint(x: 5, y: 195), .bottomLeft),
            (NSPoint(x: 195, y: 195), .bottomRight),
            (NSPoint(x: 100, y: 195), .bottom),
            (NSPoint(x: 5, y: 100), .left),
            (NSPoint(x: 195, y: 100), .right),
            (NSPoint(x: 100, y: 100), .none),
            (NSPoint(x: 10, y: 10), .none),      // exactly on the zone edge is outside it
            (NSPoint(x: 190, y: 190), .none),
        ]
        for (point, expected) in cases {
            XCTAssertEqual(sut.getResizeType(at: point), expected, "\(point)")
        }
    }

    func test_mouseDown_makesViewFirstResponder() {
        let window = fHostWindow()
        window.contentView?.addSubview(sut)
        sut.mouseDown(with: fMouseEvent(.leftMouseDown, at: NSPoint(x: 50, y: 50), window: window))
        XCTAssertTrue(window.firstResponder === sut)
    }
}
