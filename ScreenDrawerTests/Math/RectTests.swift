//
//  RectTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class RectTests: XCTestCase {

    private let start = NSPoint(x: 10, y: 10)
    private let expected = NSRect(x: 5, y: 5, width: 5, height: 5)

    func test_from_endInEachQuadrant_normalisesRect() {
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 15, y: 15)), NSRect(x: 10, y: 10, width: 5, height: 5))
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 5, y: 15)), NSRect(x: 5, y: 10, width: 5, height: 5))
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 5, y: 5)), expected)
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 15, y: 5)), NSRect(x: 10, y: 5, width: 5, height: 5))
    }

    func test_from_samePoint_isEmptyRectAtPoint() {
        assertEqual(NSRect.from(start: start, diagonallyOpposite: start), NSRect(x: 10, y: 10, width: 0, height: 0))
    }
}
