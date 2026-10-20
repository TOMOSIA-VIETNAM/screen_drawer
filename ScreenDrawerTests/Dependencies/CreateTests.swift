//
//  CreateTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class CreateTests: XCTestCase {

    func test_create_runsSetupOnNewInstance_andReturnsIt() {
        var configured: NSView?
        let view: NSView = create {
            $0.identifier = NSUserInterfaceItemIdentifier("made")
            configured = $0
        }
        XCTAssertEqual(view.identifier?.rawValue, "made")
        XCTAssertTrue(configured === view)
    }
}
