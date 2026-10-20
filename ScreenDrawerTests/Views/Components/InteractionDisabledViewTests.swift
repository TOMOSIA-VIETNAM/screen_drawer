//
//  InteractionDisabledViewTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class InteractionDisabledViewTests: XCTestCase {

    func test_hitTest_pointInside_returnsNilSoClicksPassThrough() {
        let view = InteractionDisabledView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        view.addSubview(NSView(frame: NSRect(x: 0, y: 0, width: 50, height: 50)))
        XCTAssertNil(view.hitTest(NSPoint(x: 10, y: 10)))
        XCTAssertNil(view.hitTest(NSPoint(x: 80, y: 80)))
    }
}
