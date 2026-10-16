//
//  Assertions.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest

func assertEqual(_ p: CGPoint, _ q: CGPoint, accuracy: CGFloat = 0.0001, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(p.x, q.x, accuracy: accuracy, "x of \(p) vs \(q)", file: file, line: line)
    XCTAssertEqual(p.y, q.y, accuracy: accuracy, "y of \(p) vs \(q)", file: file, line: line)
}

func assertEqual(_ r: CGRect, _ s: CGRect, accuracy: CGFloat = 0.0001, file: StaticString = #filePath, line: UInt = #line) {
    assertEqual(r.origin, s.origin, accuracy: accuracy, file: file, line: line)
    XCTAssertEqual(r.width, s.width, accuracy: accuracy, "width of \(r) vs \(s)", file: file, line: line)
    XCTAssertEqual(r.height, s.height, accuracy: accuracy, "height of \(r) vs \(s)", file: file, line: line)
}
