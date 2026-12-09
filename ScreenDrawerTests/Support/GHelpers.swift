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

/// A hotkey registration that grabs nothing: it only remembers what it was registered with
final class GFakeHotKey: HotKeyRegistration {
    let keyCombo: KeyCombo
    let handler: () -> Void
    var isPaused = false

    init(keyCombo: KeyCombo, handler: @escaping () -> Void) {
        self.keyCombo = keyCombo
        self.handler = handler
    }
}

/// `GlobalShortcuts` saving to test-only defaults keys and registering fakes. Call `restore()` in tearDown.
final class GShortcutsFixture {
    static let toggleAppKey = "qd.test.G.toggleAppShortcut"
    static let recordKey = "qd.test.G.recordShortcut"
    static let passThroughKey = "qd.test.G.passThroughShortcut"

    private let sandbox = PersistenceSandbox(keys: [toggleAppKey, recordKey, passThroughKey])
    /// Every registration, oldest first; released ones stay in the list
    private(set) var registered: [GFakeHotKey] = []
    private(set) lazy var shortcuts = GlobalShortcuts(
        stores: [.toggleApp: Storable(stringLiteral: Self.toggleAppKey),
                 .record: Storable(stringLiteral: Self.recordKey),
                 .passThrough: Storable(stringLiteral: Self.passThroughKey)],
        register: { [unowned self] keyCombo, handler in
            let hotKey = GFakeHotKey(keyCombo: keyCombo, handler: handler)
            self.registered.append(hotKey)
            return hotKey
        })

    func restore() {
        sandbox.restore()
    }
}

let gControlOptionX = KeyCombo(key: .x, modifiers: [.control, .option])
