//
//  ColorViewTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class ColorViewTests: XCTestCase {

    private func assertToolbarStyle(_ view: NSVisualEffectView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(view.isHidden, file: file, line: line)
        XCTAssertEqual(view.material, .hudWindow, file: file, line: line)
        XCTAssertEqual(view.blendingMode, .behindWindow, file: file, line: line)
        XCTAssertEqual(view.state, .active, file: file, line: line)
        XCTAssertEqual(view.appearance?.name, .vibrantDark, file: file, line: line)
        XCTAssertEqual(view.layer?.cornerRadius, Constants.toolbarCornerRadius, file: file, line: line)
        XCTAssertEqual(view.layer?.borderWidth, 1, file: file, line: line)
        XCTAssertNotNil(view.maskImage, file: file, line: line)
    }

    func test_initFrame_appliesToolbarStyle() {
        assertToolbarStyle(ColorView(frame: .zero))
    }

    func test_initCoder_appliesToolbarStyle() throws {
        let view = try XCTUnwrap(fDecode(ColorView.self, archiving: NSVisualEffectView()))
        assertToolbarStyle(view)
    }
}
