//
//  PointTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class PointTests: XCTestCase {

    func test_offset_addsBothAxes() {
        assertEqual(NSPoint(x: 1, y: 2).offset(x: 3, y: -4), NSPoint(x: 4, y: -2))
    }

    func test_offset_defaults_keepPoint() {
        assertEqual(NSPoint(x: 1, y: 2).offset(), NSPoint(x: 1, y: 2))
        assertEqual(NSPoint(x: 1, y: 2).offset(y: 1), NSPoint(x: 1, y: 3))
    }
}
