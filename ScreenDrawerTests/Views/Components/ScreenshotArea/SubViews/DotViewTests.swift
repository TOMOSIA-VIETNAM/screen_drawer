//
//  DotViewTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class DotViewTests: XCTestCase {

    private func assertDotStyle(_ view: DotView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(view.wantsLayer, file: file, line: line)
        XCTAssertFalse(view.translatesAutoresizingMaskIntoConstraints, file: file, line: line)
        XCTAssertEqual(view.layer?.backgroundColor, NSColor.gray.cgColor, file: file, line: line)
        XCTAssertEqual(view.layer?.cornerRadius, 6, file: file, line: line)
        XCTAssertEqual(view.layer?.borderWidth, 1, file: file, line: line)
        XCTAssertEqual(view.layer?.borderColor, NSColor.white.cgColor, file: file, line: line)
        XCTAssertEqual(view.frame.size, NSSize(width: 10, height: 10), file: file, line: line)
    }

    func test_initFrame_isTenPointGreyDotWithWhiteBorder() {
        assertDotStyle(DotView(frame: NSRect(x: 3, y: 4, width: 50, height: 50)))
    }

    func test_initCoder_appliesSameStyle() throws {
        assertDotStyle(try XCTUnwrap(fDecode(DotView.self, archiving: NSView())))
    }
}
