//
//  TextBarViewTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class TextBarViewTests: XCTestCase {

    private func pan(_ view: TextBarView, _ state: NSGestureRecognizer.State, at location: NSPoint) throws {
        let recognizer = try XCTUnwrap(view.gestureRecognizers.first { $0 is NSPanGestureRecognizer })
        let gesture = FFakePanGesture()
        gesture.fakeState = state
        gesture.fakeLocation = location
        view.perform(recognizer.action, with: gesture)
    }

    func test_textAlignment_mapsToAppKitAlignment() {
        XCTAssertEqual(TextAlignment.allCases, [.left, .center, .right])
        XCTAssertEqual(TextAlignment.left.alignment, .left)
        XCTAssertEqual(TextAlignment.center.alignment, .center)
        XCTAssertEqual(TextAlignment.right.alignment, .right)
    }

    private func assertStructure(_ view: TextBarView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(view.subviews.contains(view.textAlignmentRadioGroup), file: file, line: line)
        XCTAssertEqual(view.textAlignmentRadioGroup.buttons.map { $0.representedItem }, [.left, .center, .right], file: file, line: line)
        XCTAssertEqual(view.textAlignmentRadioGroup.stack.orientation, .horizontal, file: file, line: line)
        XCTAssertEqual(view.layer?.backgroundColor, Color.textBarBackground.cgColor, file: file, line: line)
        XCTAssertEqual(view.layer?.cornerRadius, Constants.toolbarCornerRadius, file: file, line: line)
        XCTAssertEqual(view.gestureRecognizers.filter { $0 is NSPanGestureRecognizer }.count, 1, file: file, line: line)
    }

    func test_initFrame_buildsAlignmentPickerAndDragGesture() {
        let view = TextBarView(frame: .zero)
        assertStructure(view)
        XCTAssertEqual(view.textAlignment, .left)
    }

    func test_initCoder_buildsSameStructure() throws {
        assertStructure(try XCTUnwrap(fDecode(TextBarView.self, archiving: NSView())))
    }

    func test_settingTextAlignment_selectsItInPicker() {
        let view = TextBarView(frame: .zero)
        view.textAlignment = .center
        XCTAssertEqual(view.textAlignmentRadioGroup.selectedItem.value, .center)
        view.textAlignment = .right
        XCTAssertEqual(view.textAlignmentRadioGroup.selectedItem.value, .right)
    }

    func test_drag_movesBarWithinSuperview() throws {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 500, height: 500))
        let view = TextBarView(frame: NSRect(x: 50, y: 60, width: 100, height: 40))
        container.addSubview(view)

        try pan(view, .began, at: NSPoint(x: 10, y: 10))
        XCTAssertEqual(view.currentPoint, NSPoint(x: 10, y: 10))
        try pan(view, .changed, at: NSPoint(x: 25, y: 40))
        try pan(view, .changed, at: NSPoint(x: 30, y: 40))

        assertEqual(view.frame.origin, CGPoint(x: 70, y: 90))
        XCTAssertEqual(view.currentPoint, NSPoint(x: 30, y: 40))
    }

    func test_drag_endedOrOtherStates_doNotMove() throws {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 500, height: 500))
        let view = TextBarView(frame: NSRect(x: 50, y: 60, width: 100, height: 40))
        container.addSubview(view)

        try pan(view, .began, at: NSPoint(x: 10, y: 10))
        try pan(view, .ended, at: NSPoint(x: 100, y: 100))

        assertEqual(view.frame.origin, CGPoint(x: 50, y: 60))
    }
}
