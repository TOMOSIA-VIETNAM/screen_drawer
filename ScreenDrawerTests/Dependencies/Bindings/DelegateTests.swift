//
//  DelegateTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

private struct DelegateTestError: Error { }

final class DelegateTests: XCTestCase {

    func test_execute_withoutAction_returnsDefault() {
        let delegate = Delegate<Int, String>("default")
        XCTAssertEqual(delegate.execute(1), "default")
    }

    func test_execute_returnsActionResult_withArguments() {
        let delegate = Delegate<Int, String>("default")
        delegate.action = { "got \($0)" }
        XCTAssertEqual(delegate.execute(3), "got 3")
    }

    func test_execute_throwingAction_returnsDefault() {
        let delegate = Delegate<Int, Bool>(false)
        delegate.action = { _ in throw DelegateTestError() }
        XCTAssertFalse(delegate.execute(1))
    }
}
