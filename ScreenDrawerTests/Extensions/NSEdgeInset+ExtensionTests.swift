//
//  NSEdgeInset+ExtensionTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NSEdgeInsetExtensionTests: XCTestCase {

    func test_allEdges_setsEveryEdge() {
        let insets = NSEdgeInsets.allEdges(7.5)
        XCTAssertEqual(insets.top, 7.5)
        XCTAssertEqual(insets.left, 7.5)
        XCTAssertEqual(insets.bottom, 7.5)
        XCTAssertEqual(insets.right, 7.5)
    }

    func test_allEdges_zero() {
        let insets = NSEdgeInsets.allEdges(0)
        XCTAssertEqual([insets.top, insets.left, insets.bottom, insets.right], [0, 0, 0, 0])
    }
}
