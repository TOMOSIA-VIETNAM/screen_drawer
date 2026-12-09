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

import Carbon.HIToolbox
import HotKey
import XCTest
@testable import Screen_Draw

final class ShortcutRecorderTests: XCTestCase {
    private var sut: ShortcutRecorder!
    private var recorded: [KeyCombo] = []
    private var recordingChanges: [Bool] = []

    override func setUp() {
        super.setUp()
        sut = ShortcutRecorder(keyCombo: GlobalShortcuts.Action.record.defaultKeyCombo)
        recorded = []
        recordingChanges = []
        sut.recorded.value(self) { [weak self] in self?.recorded.append($0) }
        sut.recordingChanged.value(self) { [weak self] in self?.recordingChanges.append($0) }
    }

    override func tearDown() {
        sut.stopRecording()
        sut = nil
        super.tearDown()
    }

    private func click() {
        XCTAssertTrue(NSApp.sendAction(sut.action!, to: sut.target, from: sut))
    }

    private func key(_ code: Int, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        makeDKeyEvent(code, flags)
    }

    func test_init_showsCombinationAsRoundedButton() {
        XCTAssertEqual(sut.title, "⌥R")
        XCTAssertEqual(sut.bezelStyle, .rounded)
        XCTAssertFalse(sut.isRecording)
    }

    func test_keyCombo_change_updatesTitle() {
        sut.keyCombo = gControlOptionX
        XCTAssertEqual(sut.title, "⌃⌥X")
    }

    func test_click_startsRecording() {
        click()
        XCTAssertTrue(sut.isRecording)
        XCTAssertEqual(sut.title, Copy("settings.shortcuts.recording"))
        XCTAssertEqual(recordingChanges, [true])
    }

    func test_comboWithOption_isRecordedAndSwallowed() {
        click()

        XCTAssertNil(sut.handle(key(kVK_ANSI_X, [.control, .option, .capsLock])))

        XCTAssertEqual(recorded, [gControlOptionX], "caps lock and other flags are dropped")
        XCTAssertFalse(sut.isRecording)
        XCTAssertEqual(sut.title, "⌥R", "the owner decides whether to show the new combination")
        XCTAssertEqual(recordingChanges, [true, false])
    }

    func test_comboWithoutOptionOrControl_isRefusedAndKeepsRecording() {
        click()

        XCTAssertNil(sut.handle(key(kVK_ANSI_X)))
        XCTAssertNil(sut.handle(key(kVK_ANSI_X, [.command])))
        XCTAssertNil(sut.handle(key(kVK_ANSI_X, [.shift, .command])))

        XCTAssertTrue(recorded.isEmpty)
        XCTAssertTrue(sut.isRecording)
    }

    func test_escape_cancels() {
        click()

        XCTAssertNil(sut.handle(key(kVK_Escape)))

        XCTAssertTrue(recorded.isEmpty)
        XCTAssertFalse(sut.isRecording)
        XCTAssertEqual(sut.title, "⌥R")
    }

    func test_escapeWithModifier_isACombination() {
        click()
        XCTAssertNil(sut.handle(key(kVK_Escape, [.option])))
        XCTAssertEqual(recorded, [KeyCombo(key: .escape, modifiers: [.option])])
    }

    func test_clickElsewhere_cancelsAndPassesThrough() {
        click()
        let event = makeDMouseEvent(at: .zero)

        XCTAssertTrue(sut.handle(event) === event)
        XCTAssertFalse(sut.isRecording)
    }

    func test_clickOnItself_cancelsWithoutStartingAgain() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        sut.frame = NSRect(x: 10, y: 10, width: 80, height: 30)
        window.contentView?.addSubview(sut)
        click()
        let onButton = NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: 20, y: 20), modifierFlags: [], timestamp: 0,
                                          windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!

        XCTAssertNil(sut.handle(onButton))
        XCTAssertFalse(sut.isRecording)
        window.close()
    }

    func test_monitor_seesKeyPressesWhileRecordingOnly() {
        click()
        NSApp.sendEvent(key(kVK_ANSI_X, [.control, .option]))
        XCTAssertEqual(recorded, [gControlOptionX])

        NSApp.sendEvent(key(kVK_ANSI_Y, [.control, .option]))
        XCTAssertEqual(recorded.count, 1, "the monitor is removed once recorded")
    }

    func test_removedFromWindow_stopsRecording() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(sut)
        click()

        sut.removeFromSuperview()

        XCTAssertFalse(sut.isRecording)
        XCTAssertEqual(recordingChanges, [true, false])
    }

    func test_stopRecording_whenIdle_sendsNothing() {
        sut.stopRecording()
        XCTAssertTrue(recordingChanges.isEmpty)
    }

    func test_deinit_whileRecording_endsRecording() {
        autoreleasepool { click() }
        sut = nil
        XCTAssertEqual(recordingChanges, [true, false])
        sut = ShortcutRecorder(keyCombo: gControlOptionX)
    }
}
