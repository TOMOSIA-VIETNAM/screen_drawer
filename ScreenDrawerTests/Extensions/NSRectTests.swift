//
//  NSRectTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NSRectTests: XCTestCase {

    private let rect = NSRect(x: 10, y: 20, width: 30, height: 40)

    private let screen = NSRect(x: 0, y: 0, width: 300, height: 100)

    func test_flipped_measuresYFromTheTopOfTheScreen() {
        assertEqual(rect.flipped(screenFrame: screen), NSRect(x: 10, y: 40, width: 30, height: 40))
    }

    func test_flipped_usesScreenMaxY() {
        let raised = NSRect(x: 0, y: 50, width: 300, height: 100)
        assertEqual(rect.flipped(screenFrame: raised), NSRect(x: 10, y: 90, width: 30, height: 40))
    }

    func test_flipped_withMenuBar_movesDown() {
        assertEqual(rect.flipped(screenFrame: screen, menuBarHeight: 24), NSRect(x: 10, y: 64, width: 30, height: 40))
    }

    func test_flipped_noScreenNoMenu_usesZero() {
        assertEqual(rect.flipped(screenFrame: nil, menuBarHeight: nil), NSRect(x: 10, y: -60, width: 30, height: 40))
    }

    func test_flipped_twice_isIdentity() {
        assertEqual(rect.flipped(screenFrame: screen).flipped(screenFrame: screen), rect)
    }

    func test_flippedScreenBounds_usesPrimaryScreen() {
        assertEqual(rect.flippedScreenBounds, rect.flipped(screenFrame: NSScreen.screens.first?.frame))
    }

    func test_flippedWithoutMenuScreenBounds_addsMenuBarHeight() {
        let menuBar = NSApplication.shared.mainMenu?.menuBarHeight ?? 0
        assertEqual(rect.flippedWitoutMenuScreenBounds,
                    rect.flipped(screenFrame: NSScreen.screens.first?.frame).offsetBy(dx: 0, dy: menuBar))
    }
}
