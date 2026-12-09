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

import HotKey
import XCTest
@testable import Screen_Draw

final class GlobalShortcutsTests: XCTestCase {
    private var fixture: GShortcutsFixture!
    private var sut: GlobalShortcuts { fixture.shortcuts }
    private var changed: [GlobalShortcuts.Action] = []
    private var pressed: [GlobalShortcuts.Action] = []

    override func setUp() {
        super.setUp()
        fixture = GShortcutsFixture()
        changed = []
        pressed = []
        sut.shortcutChanged.value(self) { [weak self] in self?.changed.append($0) }
    }

    override func tearDown() {
        fixture.restore()
        fixture = nil
        super.tearDown()
    }

    private func start() {
        sut.start(handlers: [
            .toggleApp: { [unowned self] in self.pressed.append(.toggleApp) },
            .record: { [unowned self] in self.pressed.append(.record) },
            .passThrough: { [unowned self] in self.pressed.append(.passThrough) },
        ])
    }

    /// The registration currently live for `action` (the latest one with its combination)
    private func live(_ action: GlobalShortcuts.Action) -> GFakeHotKey? {
        fixture.registered.last { $0.keyCombo == sut.keyCombo(for: action) }
    }

    private var savedToggleApp: KeyCombo? {
        Storable<KeyCombo>(stringLiteral: GShortcutsFixture.toggleAppKey).value
    }

    // MARK: Defaults

    func test_defaults_areOptionTabOptionRAndOptionP() {
        XCTAssertEqual(GlobalShortcuts.Action.toggleApp.defaultKeyCombo, KeyCombo(key: .tab, modifiers: [.option]))
        XCTAssertEqual(GlobalShortcuts.Action.record.defaultKeyCombo, KeyCombo(key: .r, modifiers: [.option]))
        XCTAssertEqual(GlobalShortcuts.Action.passThrough.defaultKeyCombo, KeyCombo(key: .p, modifiers: [.option]))
        XCTAssertEqual(GlobalShortcuts.Action.passThrough.defaultKeyCombo.description, "⌥P")
        XCTAssertEqual(GlobalShortcuts.Action.toggleApp.defaultKeyCombo.description, "⌥⇥")
        XCTAssertEqual(GlobalShortcuts.Action.record.defaultKeyCombo.description, "⌥R")
    }

    func test_keyCombo_nothingSaved_isDefault() {
        XCTAssertEqual(sut.keyCombo(for: .toggleApp), GlobalShortcuts.Action.toggleApp.defaultKeyCombo)
        XCTAssertEqual(sut.keyCombo(for: .record), GlobalShortcuts.Action.record.defaultKeyCombo)
    }

    func test_keyCombo_savedEarlier_isReadBack() {
        var store = Storable<KeyCombo>(stringLiteral: GShortcutsFixture.recordKey)
        store.value = gControlOptionX
        XCTAssertEqual(sut.keyCombo(for: .record), gControlOptionX)
    }

    func test_keyCombo_actionWithoutStore_isDefault() {
        let shortcuts = GlobalShortcuts(stores: [:], register: { GFakeHotKey(keyCombo: $0, handler: $1) })
        XCTAssertFalse(shortcuts.setKeyCombo(KeyCombo(key: .r, modifiers: [.option]), for: .toggleApp), "⌥R is the record default")
        XCTAssertTrue(shortcuts.setKeyCombo(gControlOptionX, for: .toggleApp))
        XCTAssertEqual(shortcuts.keyCombo(for: .toggleApp), GlobalShortcuts.Action.toggleApp.defaultKeyCombo, "nowhere to save it")
    }

    func test_shared_usesPersistenceKeys() {
        XCTAssertTrue(GlobalShortcuts.shared === GlobalShortcuts.shared)
        let sandbox = PersistenceSandbox(keys: ["qd.toggleAppShortcut", "qd.recordShortcut", "qd.passThroughShortcut"])
        defer { sandbox.restore() }
        Persistence.recordShortcut.value = gControlOptionX
        Persistence.passThroughShortcut.value = KeyCombo(key: .x, modifiers: [.option])
        XCTAssertEqual(GlobalShortcuts().keyCombo(for: .record), gControlOptionX)
        XCTAssertEqual(GlobalShortcuts().keyCombo(for: .passThrough), KeyCombo(key: .x, modifiers: [.option]))
        XCTAssertEqual(GlobalShortcuts().keyCombo(for: .toggleApp), GlobalShortcuts.Action.toggleApp.defaultKeyCombo)
    }

    // MARK: start

    func test_start_registersEachShortcutWithItsHandler() throws {
        start()

        XCTAssertEqual(fixture.registered.map(\.keyCombo), [GlobalShortcuts.Action.toggleApp.defaultKeyCombo,
                                                            GlobalShortcuts.Action.record.defaultKeyCombo,
                                                            GlobalShortcuts.Action.passThrough.defaultKeyCombo])
        try XCTUnwrap(live(.record)).handler()
        try XCTUnwrap(live(.passThrough)).handler()
        try XCTUnwrap(live(.toggleApp)).handler()
        XCTAssertEqual(pressed, [.record, .passThrough, .toggleApp])
    }

    func test_start_withoutHandler_registersNothingForThatAction() {
        sut.start(handlers: [.record: {}])
        XCTAssertEqual(fixture.registered.map(\.keyCombo), [GlobalShortcuts.Action.record.defaultKeyCombo])
    }

    // MARK: setKeyCombo

    func test_setKeyCombo_savesReregistersAndAnnounces() throws {
        start()

        XCTAssertTrue(sut.setKeyCombo(gControlOptionX, for: .toggleApp))

        XCTAssertEqual(savedToggleApp, gControlOptionX)
        XCTAssertEqual(sut.keyCombo(for: .toggleApp), gControlOptionX)
        XCTAssertEqual(fixture.registered.count, 4)
        try XCTUnwrap(live(.toggleApp)).handler()
        XCTAssertEqual(pressed, [.toggleApp])
        XCTAssertEqual(changed, [.toggleApp])
    }

    func test_setKeyCombo_beforeStart_savesWithoutRegistering() {
        XCTAssertTrue(sut.setKeyCombo(gControlOptionX, for: .record))
        XCTAssertTrue(fixture.registered.isEmpty)
        XCTAssertEqual(changed, [.record])
    }

    func test_setKeyCombo_usedByOtherAction_isRefused() {
        start()

        XCTAssertFalse(sut.setKeyCombo(GlobalShortcuts.Action.record.defaultKeyCombo, for: .toggleApp))

        XCTAssertNil(savedToggleApp)
        XCTAssertEqual(fixture.registered.count, 3)
        XCTAssertTrue(changed.isEmpty)
    }

    func test_setKeyCombo_sameAsItsOwn_isAccepted() {
        XCTAssertTrue(sut.setKeyCombo(GlobalShortcuts.Action.toggleApp.defaultKeyCombo, for: .toggleApp))
        XCTAssertEqual(changed, [.toggleApp])
    }

    func test_setKeyCombo_nil_restoresDefault() {
        sut.setKeyCombo(gControlOptionX, for: .toggleApp)
        XCTAssertTrue(sut.setKeyCombo(nil, for: .toggleApp))
        XCTAssertEqual(sut.keyCombo(for: .toggleApp), GlobalShortcuts.Action.toggleApp.defaultKeyCombo)
    }

    // MARK: restoreDefaults

    func test_restoreDefaults_afterSwap_clearsSavedAndReregistersBoth() {
        start()
        sut.setKeyCombo(gControlOptionX, for: .toggleApp)
        sut.setKeyCombo(GlobalShortcuts.Action.toggleApp.defaultKeyCombo, for: .record)
        sut.setKeyCombo(GlobalShortcuts.Action.record.defaultKeyCombo, for: .toggleApp)
        changed = []
        let before = fixture.registered.count

        sut.restoreDefaults()

        XCTAssertNil(savedToggleApp)
        XCTAssertNil(Storable<KeyCombo>(stringLiteral: GShortcutsFixture.recordKey).value)
        XCTAssertEqual(fixture.registered.dropFirst(before).map(\.keyCombo),
                       [GlobalShortcuts.Action.toggleApp.defaultKeyCombo, GlobalShortcuts.Action.record.defaultKeyCombo,
                        GlobalShortcuts.Action.passThrough.defaultKeyCombo])
        XCTAssertEqual(changed, [.toggleApp, .record, .passThrough])
    }

    // MARK: isPaused

    func test_isPaused_appliesToCurrentAndLaterHotKeys() throws {
        start()

        sut.isPaused = true
        XCTAssertTrue(fixture.registered.allSatisfy(\.isPaused))

        sut.setKeyCombo(gControlOptionX, for: .record)
        XCTAssertTrue(try XCTUnwrap(live(.record)).isPaused, "a hotkey registered while paused starts paused")

        sut.isPaused = false
        XCTAssertFalse(try XCTUnwrap(live(.record)).isPaused)
        XCTAssertFalse(try XCTUnwrap(live(.toggleApp)).isPaused)
    }

    // MARK: KeyCombo storage

    func test_keyCombo_storedObject_roundTrips() throws {
        let primitive = try XCTUnwrap(gControlOptionX.toPrimitive())
        XCTAssertEqual(KeyCombo.from(primitive: primitive), gControlOptionX)
        XCTAssertNil(KeyCombo.from(primitive: ["keyCode": "x"]))
    }

    func test_defaultRegistration_isARealHotKey() {
        // A combination nobody uses, so the real registration disturbs nothing while the test runs
        let unusual = KeyCombo(key: .f19, modifiers: [.control, .option, .shift, .command])
        let shortcuts = GlobalShortcuts(stores: [.record: Storable(stringLiteral: GShortcutsFixture.recordKey)])
        shortcuts.setKeyCombo(unusual, for: .record)

        shortcuts.start(handlers: [.record: {}])
        shortcuts.isPaused = true

        XCTAssertEqual(shortcuts.keyCombo(for: .record), unusual)
        let hotKey: HotKeyRegistration = HotKey(keyCombo: unusual)
        hotKey.isPaused = true
        XCTAssertTrue(hotKey.isPaused)
    }
}
