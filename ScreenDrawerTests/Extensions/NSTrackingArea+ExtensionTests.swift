//
//  NSTrackingArea+ExtensionTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NSTrackingAreaExtensionTests: XCTestCase {

    func test_standardTrackingArea_tracksWholeViewAlways() {
        let view = NSView(frame: NSRect(x: 5, y: 5, width: 40, height: 30))
        let area = NSTrackingArea.standardTrackingArea(for: view)

        assertEqual(area.rect, view.bounds)
        XCTAssertEqual(area.options, [.activeAlways, .inVisibleRect, .mouseEnteredAndExited, .mouseMoved])
        XCTAssertTrue(area.owner === view)
        XCTAssertNil(area.userInfo)
    }

    func test_setup_replacesExistingAreasWithOneStandardArea() {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 40, height: 30))
        let old = NSTrackingArea(rect: .zero, options: [.activeInKeyWindow, .mouseMoved], owner: view, userInfo: nil)
        view.addTrackingArea(old)

        NSTrackingArea.setup(in: view)
        NSTrackingArea.setup(in: view)

        XCTAssertEqual(view.trackingAreas.count, 1)
        XCTAssertFalse(view.trackingAreas.contains(old))
        XCTAssertEqual(view.trackingAreas.first?.options, [.activeAlways, .inVisibleRect, .mouseEnteredAndExited, .mouseMoved])
    }
}
