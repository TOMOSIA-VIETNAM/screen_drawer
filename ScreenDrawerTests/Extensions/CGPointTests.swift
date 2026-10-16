//
//  CGPointTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class CGPointTests: XCTestCase {

    func test_minus_subtractsEachAxis() {
        assertEqual(CGPoint(x: 5, y: -1) - CGPoint(x: 2, y: 3), CGPoint(x: 3, y: -4))
    }

    func test_plus_addsEachAxis() {
        assertEqual(CGPoint(x: 5, y: -1) + CGPoint(x: 2, y: 3), CGPoint(x: 7, y: 2))
    }

    func test_plusThenMinus_roundTrips() {
        let p = CGPoint(x: 1.5, y: 2.25), q = CGPoint(x: -4, y: 8)
        assertEqual(p + q - q, p)
    }
}
