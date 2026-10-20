//
//  Numbers+ExtensionTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NumbersExtensionTests: XCTestCase {

    func test_f_convertsIntToCGFloat() {
        XCTAssertEqual(3.f, CGFloat(3))
        XCTAssertEqual(0.f, CGFloat(0))
        XCTAssertEqual((-12).f, CGFloat(-12))
    }
}
