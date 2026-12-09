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

final class AreaDrawingViewTests: XCTestCase {
    private var sut: AreaDrawingView!
    private var hostWindow: NSWindow!
    private let target = Window(frame: CGRect(x: 100, y: 100, width: 300, height: 200), applicationName: "Other", refNumber: 4242)

    override func setUp() {
        super.setUp()
        sut = AreaDrawingView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        sut.windowAtPoint = { [target] _ in target }
        sut.allWindows = { [target] in [target] }
        hostWindow = fHostWindow()
    }

    override func tearDown() {
        sut.isHidden = true   // closes any highlight window still on screen
        sut = nil
        hostWindow = nil
        super.tearDown()
    }

    /// Puts the view in an off-screen window, ready to highlight the window under the pointer.
    private func showInWindow() {
        hostWindow.contentView?.addSubview(sut)
        sut.firstDisplay = true
    }

    private func mouse(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat) -> NSEvent {
        fMouseEvent(type, at: NSPoint(x: x, y: y))
    }

    // MARK: - Setup

    private func assertStructure(_ view: AreaDrawingView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(view.subviews, [view.backgroundView, view.areaView], file: file, line: line)
        XCTAssertEqual(view.trackingAreas.count, 1, file: file, line: line)
        XCTAssertEqual(view.backgroundView.layer?.backgroundColor, NSColor.black.withAlphaComponent(0.5).cgColor, file: file, line: line)
        XCTAssertEqual(view.areaView.layer?.cornerRadius, 5, file: file, line: line)
        XCTAssertFalse(view.isDrawingRect.value, file: file, line: line)
        XCTAssertFalse(view.isDragging.value, file: file, line: line)
        XCTAssertNil(view.highlightWindowController, file: file, line: line)
    }

    func test_initFrame_buildsDimmedBackgroundAndEmptyArea() {
        assertStructure(sut)
        assertEqual(sut.areaFrame, .zero)
    }

    func test_initCoder_buildsSameStructure() throws {
        assertStructure(try XCTUnwrap(fDecode(AreaDrawingView.self, archiving: NSView())))
    }

    // MARK: - Window highlight

    func test_trackMouse_overWindow_highlightsIt() throws {
        showInWindow()

        sut.trackMouse(at: NSPoint(x: 150, y: 150))

        let highlight = try XCTUnwrap(sut.highlightWindowController)
        XCTAssertEqual(highlight.windownNumber, 4242)
        XCTAssertEqual(highlight.window?.frame, target.frame)
        XCTAssertEqual(highlight.window?.isVisible, true)
        XCTAssertNotNil(sut.backgroundView.layer?.mask, "a hole is cut over the highlighted window")
    }

    func test_trackMouse_movingToAnotherWindow_replacesHighlight() throws {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        let first = try XCTUnwrap(sut.highlightWindowController)
        let other = Window(frame: CGRect(x: 500, y: 100, width: 200, height: 200), applicationName: "Another", refNumber: 4343)
        sut.windowAtPoint = { _ in other }

        sut.trackMouse(at: NSPoint(x: 560, y: 160))

        XCTAssertFalse(sut.highlightWindowController === first)
        XCTAssertEqual(sut.highlightWindowController?.windownNumber, 4343)
        XCTAssertEqual(first.window?.isVisible, false)
    }

    func test_trackMouse_withinSameWindow_keepsHighlight() throws {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        let first = try XCTUnwrap(sut.highlightWindowController)

        sut.trackMouse(at: NSPoint(x: 160, y: 160))

        XCTAssertTrue(sut.highlightWindowController === first, "no new highlight window per mouse move")
        XCTAssertEqual(first.window?.isVisible, true)
    }

    func test_trackMouse_viewWithoutWindow_stillHighlights() {
        let container = NSView()
        container.addSubview(sut)
        sut.firstDisplay = true
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        XCTAssertNotNil(sut.highlightWindowController)
        XCTAssertEqual(sut.highlightWindowController?.windownNumber, 4242)
    }

    func test_trackMouse_whenNotHighlightable_removesHighlight() {
        let cases: [(String, (AreaDrawingView) -> Void)] = [
            ("no window under pointer", { $0.windowAtPoint = { _ in nil } }),
            ("not displayed yet", { $0.firstDisplay = false }),
            ("removed from superview", { $0.removeFromSuperview() }),
        ]
        for (name, makeUnhighlightable) in cases {
            showInWindow()
            sut.trackMouse(at: NSPoint(x: 150, y: 150))
            XCTAssertNotNil(sut.highlightWindowController, name)

            makeUnhighlightable(sut)
            sut.trackMouse(at: NSPoint(x: 151, y: 151))

            XCTAssertNil(sut.highlightWindowController, name)
            sut.windowAtPoint = { [target] _ in target }
        }
    }

    func test_mouseMovedEventInApp_highlightsWindowUnderPointer() throws {
        showInWindow()
        // Mouse moves over this app reach the view through its local event monitor
        NSApp.sendEvent(fMouseEvent(.mouseMoved, at: .zero))

        XCTAssertEqual(sut.highlightWindowController?.windownNumber, 4242)
    }

    func test_trackMouse_whileHidden_isIgnored() {
        showInWindow()
        sut.isHidden = true
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        XCTAssertNil(sut.highlightWindowController)
    }

    func test_trackMouse_whileDrawingRect_isIgnored() throws {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        let highlight = try XCTUnwrap(sut.highlightWindowController)

        sut.isDrawingRect.value = true
        sut.windowAtPoint = { _ in nil }
        sut.trackMouse(at: NSPoint(x: 400, y: 400))

        XCTAssertTrue(sut.highlightWindowController === highlight)
    }

    func test_isDragging_hidesHighlightUntilDragEnds() throws {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        let window = try XCTUnwrap(sut.highlightWindowController?.window)

        sut.isDragging.value = true
        XCTAssertFalse(window.isVisible)
        sut.isDragging.value = false
        XCTAssertTrue(window.isVisible)
    }

    func test_viewDidHide_removesHighlight() throws {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        let window = try XCTUnwrap(sut.highlightWindowController?.window)

        sut.isHidden = true

        XCTAssertNil(sut.highlightWindowController)
        XCTAssertFalse(window.isVisible)
    }

    // MARK: - Cursor and border

    func test_mouseMoved_showsLocationCursorCentredOnPointer() {
        sut.mouseMoved(with: mouse(.mouseMoved, 10, 10))
        let cursor = NSCursor.current
        XCTAssertEqual(cursor.image.size, NSSize(width: 25, height: 25))
        XCTAssertEqual(cursor.hotSpot, NSPoint(x: 12.5, y: 12.5))
        NSCursor.arrow.set()
    }

    func test_layout_keepsSingleDashedBorderAndOtherLayers() {
        let other = CALayer()
        sut.areaView.layer?.addSublayer(other)
        sut.areaView.frame = NSRect(x: 0, y: 0, width: 100, height: 100)
        sut.layout()
        sut.layout()
        let sublayers = sut.areaView.layer?.sublayers ?? []
        XCTAssertEqual(sublayers.filter { $0 is CAShapeLayer }.count, 1)
        XCTAssertTrue(sublayers.contains(other))
    }

    // MARK: - Drawing a rect

    func test_mouseDownAndDrag_drawsNormalisedRect() {
        showInWindow()
        sut.mouseDown(with: mouse(.leftMouseDown, 300, 300))
        XCTAssertTrue(sut.isDrawingRect.value)
        sut.draw(sut.bounds)
        assertEqual(sut.areaFrame, CGRect(x: 300, y: 300, width: 0, height: 0))

        sut.mouseDragged(with: mouse(.leftMouseDragged, 100, 150))
        XCTAssertTrue(sut.isDragging.value)
        sut.draw(sut.bounds)

        assertEqual(sut.areaFrame, CGRect(x: 100, y: 150, width: 200, height: 150))
        assertEqual(sut.areaView.frame, CGRect(x: 100, y: 150, width: 200, height: 150))
        XCTAssertNotNil(sut.backgroundView.layer?.mask)
    }

    func test_mouseUp_afterLargeDrag_keepsRectAndStopsDrawing() {
        showInWindow()
        sut.mouseDown(with: mouse(.leftMouseDown, 300, 300))
        sut.mouseDragged(with: mouse(.leftMouseDragged, 100, 150))
        sut.draw(sut.bounds)

        sut.mouseUp(with: mouse(.leftMouseUp, 100, 150))

        XCTAssertFalse(sut.isDragging.value)
        XCTAssertFalse(sut.isDrawingRect.value)
        assertEqual(sut.rectangle, CGRect(x: 100, y: 150, width: 200, height: 150))
        assertEqual(sut.areaFrame, CGRect(x: 100, y: 150, width: 200, height: 150))

        sut.draw(sut.bounds)   // the points are cleared, so drawing keeps the finished rect
        assertEqual(sut.areaFrame, CGRect(x: 100, y: 150, width: 200, height: 150))
    }

    func test_mouseUp_largeAreaWithoutMouseDown_onlyStopsDrawing() {
        sut.areaFrame = CGRect(x: 0, y: 0, width: 100, height: 100)
        sut.isDrawingRect.value = true
        sut.mouseUp(with: mouse(.leftMouseUp, 0, 0))
        XCTAssertFalse(sut.isDrawingRect.value)
        assertEqual(sut.rectangle, .zero)
    }

    func test_mouseUp_click_selectsHighlightedWindow() {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        sut.mouseDown(with: mouse(.leftMouseDown, 150, 150))
        sut.isDragging.value = true

        sut.mouseUp(with: mouse(.leftMouseUp, 155, 152))

        let expected = hostWindow.convertFromScreen(target.frame)
        assertEqual(sut.areaFrame, expected)
        assertEqual(sut.areaView.frame, expected)
        XCTAssertFalse(sut.isDrawingRect.value)
        XCTAssertFalse(sut.isDragging.value)
    }

    private func assertStartedOver(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(sut.isDrawingRect.value, "not stuck drawing", file: file, line: line)
        XCTAssertFalse(sut.isDragging.value, file: file, line: line)
        assertEqual(sut.areaFrame, .zero, file: file, line: line)
        assertEqual(sut.rectangle, .zero, file: file, line: line)
    }

    func test_mouseUp_clickWithNothingHighlighted_startsOver() {
        showInWindow()
        sut.windowAtPoint = { _ in nil }
        sut.mouseDown(with: mouse(.leftMouseDown, 150, 150))
        sut.draw(sut.bounds)
        sut.mouseUp(with: mouse(.leftMouseUp, 150, 150))
        assertStartedOver()

        sut.windowAtPoint = { [target] _ in target }
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        XCTAssertNotNil(sut.highlightWindowController, "the pointer highlights windows again")
    }

    func test_mouseUp_clickOnWindowThatClosed_startsOver() {
        showInWindow()
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        sut.allWindows = { [] }
        sut.mouseDown(with: mouse(.leftMouseDown, 150, 150))
        sut.mouseUp(with: mouse(.leftMouseUp, 150, 150))
        assertStartedOver()
    }

    func test_mouseUp_clickWhenViewHasNoWindow_startsOver() {
        let container = NSView()
        container.addSubview(sut)
        sut.firstDisplay = true
        sut.trackMouse(at: NSPoint(x: 150, y: 150))
        XCTAssertNotNil(sut.highlightWindowController)
        sut.mouseDown(with: mouse(.leftMouseDown, 150, 150))
        sut.mouseUp(with: mouse(.leftMouseUp, 150, 150))
        assertStartedOver()
    }

    func test_reset_clearsSelection() {
        showInWindow()
        sut.mouseDown(with: mouse(.leftMouseDown, 300, 300))
        sut.mouseDragged(with: mouse(.leftMouseDragged, 100, 150))
        sut.draw(sut.bounds)
        sut.mouseUp(with: mouse(.leftMouseUp, 100, 150))
        sut.mouseDown(with: mouse(.leftMouseDown, 10, 10))

        sut.reset()

        assertEqual(sut.areaFrame, .zero)
        assertEqual(sut.rectangle, .zero)
        assertEqual(sut.areaView.frame, .zero)
        XCTAssertNil(sut.backgroundView.layer?.mask)
        sut.draw(sut.bounds)   // the start point is gone too
        assertEqual(sut.areaFrame, .zero)
    }
}
