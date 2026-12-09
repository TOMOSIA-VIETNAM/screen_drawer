// Screen Draw
// Copyright (C) 2023 TOMOSIA
// Based on QuickDraw, Copyright (C) Max Chuquimia
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import XCTest
@testable import Screen_Draw

final class ScreenDaemonTests: XCTestCase {

    private var daemon: ScreenDaemon!
    private var owner: NSObject!
    private var changes: [(old: NSScreen?, new: NSScreen?)] = []
    private let left = BFakeScreen(frame: NSRect(x: 0, y: 0, width: 100, height: 100), displayNumber: 1)
    private let right = BFakeScreen(frame: NSRect(x: 100, y: 0, width: 100, height: 100), displayNumber: 2)

    override func setUp() {
        super.setUp()
        // A private daemon: the shared one moves the host app's window
        daemon = ScreenDaemon()
        owner = NSObject()
        changes = []
        daemon.screenChanged.value(owner) { [weak self] in self?.changes.append($0) }
    }

    override func tearDown() {
        daemon.stopTimer()
        daemon = nil
        owner = nil
        super.tearDown()
    }

    // MARK: screen(containing:in:)

    func test_screenContaining_returnsScreenUnderPoint() {
        XCTAssertTrue(ScreenDaemon.screen(containing: NSPoint(x: 150, y: 50), in: [left, right]) === right)
        XCTAssertTrue(ScreenDaemon.screen(containing: NSPoint(x: 0, y: 100), in: [left, right]) === left)
        XCTAssertTrue(ScreenDaemon.screen(containing: NSPoint(x: 100, y: 1), in: [left, right]) === right)
    }

    func test_screenContaining_pointOutsideAllScreens_isNil() {
        XCTAssertNil(ScreenDaemon.screen(containing: NSPoint(x: 500, y: 50), in: [left, right]))
        XCTAssertNil(ScreenDaemon.screen(containing: .zero, in: []))
    }

    func test_screenContaining_overlappingScreens_firstWins() {
        let mirror = BFakeScreen(frame: left.frame, displayNumber: 3)
        XCTAssertTrue(ScreenDaemon.screen(containing: NSPoint(x: 10, y: 10), in: [mirror, left]) === mirror)
    }

    // MARK: updateCurrentScreen

    func test_update_inactiveApp_changesNothing() {
        daemon.updateCurrentScreen(isAppActive: false, mouseLocation: NSPoint(x: 10, y: 10), screens: [left])
        XCTAssertNil(daemon.currentScreen.value)
        XCTAssertTrue(changes.isEmpty)
    }

    func test_update_mouseOnNewScreen_publishesOldAndNew() {
        daemon.updateCurrentScreen(isAppActive: true, mouseLocation: NSPoint(x: 10, y: 10), screens: [left, right])
        XCTAssertTrue(daemon.currentScreen.value === left)

        daemon.updateCurrentScreen(isAppActive: true, mouseLocation: NSPoint(x: 110, y: 10), screens: [left, right])
        XCTAssertTrue(daemon.currentScreen.value === right)

        XCTAssertEqual(changes.count, 2)
        XCTAssertNil(changes[0].old)
        XCTAssertTrue(changes[0].new === left)
        XCTAssertTrue(changes[1].old === left)
        XCTAssertTrue(changes[1].new === right)
    }

    func test_update_sameScreen_publishesOnce() {
        daemon.updateCurrentScreen(isAppActive: true, mouseLocation: NSPoint(x: 10, y: 10), screens: [left])
        daemon.updateCurrentScreen(isAppActive: true, mouseLocation: NSPoint(x: 20, y: 20), screens: [left])
        XCTAssertEqual(changes.count, 1)
    }

    func test_update_mouseOffAllScreens_publishesNil() {
        daemon.updateCurrentScreen(isAppActive: true, mouseLocation: NSPoint(x: 10, y: 10), screens: [left])
        daemon.updateCurrentScreen(isAppActive: true, mouseLocation: NSPoint(x: -10, y: 10), screens: [left])
        XCTAssertNil(daemon.currentScreen.value)
        XCTAssertEqual(changes.count, 2)
        XCTAssertTrue(changes[1].old === left)
        XCTAssertNil(changes[1].new)
    }

    // MARK: timer

    func test_timer_notStarted_isNil_andStopIsHarmless() {
        daemon.stopTimer()
        XCTAssertNil(daemon.timer)
    }

    func test_startTimer_schedulesRepeatingTimer() throws {
        daemon.startTimer()
        let timer = try XCTUnwrap(daemon.timer)
        XCTAssertTrue(timer.isValid)
        XCTAssertEqual(timer.timeInterval, 0.3, accuracy: 0.0001)
    }

    func test_stopTimer_invalidatesTimer() throws {
        daemon.startTimer()
        daemon.stopTimer()
        XCTAssertEqual(try XCTUnwrap(daemon.timer).isValid, false)
        daemon.stopTimer()
        XCTAssertEqual(daemon.timer?.isValid, false)
    }

    func test_startTimer_twice_replacesPreviousTimer() throws {
        daemon.startTimer()
        let first = try XCTUnwrap(daemon.timer)
        daemon.startTimer()
        XCTAssertFalse(first.isValid)
        XCTAssertTrue(try XCTUnwrap(daemon.timer).isValid)
        XCTAssertFalse(first === daemon.timer)
    }

    func test_shared_isSingleInstance() {
        XCTAssertTrue(ScreenDaemon.shared === ScreenDaemon.shared)
        XCTAssertFalse(ScreenDaemon.shared === daemon)
    }
}
