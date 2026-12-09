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

import Cocoa
import HotKey

/// A registered global hotkey as `GlobalShortcuts` holds it, so tests can register fakes instead of grabbing real keys
protocol HotKeyRegistration: AnyObject {
    var isPaused: Bool { get set }
}

extension HotKey: HotKeyRegistration {}

extension KeyCombo: StoredObject {
    typealias Primitive = [String: Any]

    func toPrimitive() -> Primitive? { dictionary }

    static func from(primitive: Primitive) -> KeyCombo? { KeyCombo(dictionary: primitive) }
}

/// The shortcuts that work while Screen Draw is in the background; the user can change them in Preferences
final class GlobalShortcuts {
    enum Action: CaseIterable {
        case toggleApp, record, passThrough

        var defaultKeyCombo: KeyCombo {
            switch self {
            case .toggleApp: return KeyCombo(key: .tab, modifiers: [.option])
            case .record: return KeyCombo(key: .r, modifiers: [.option])
            case .passThrough: return KeyCombo(key: .p, modifiers: [.option])
            }
        }
    }

    static let shared = GlobalShortcuts()

    /// Sent with the action whose shortcut changed
    let shortcutChanged: Handler<Action> = .init()

    /// While paused (e.g. Preferences is recording a new shortcut) the hotkeys reach the app as ordinary key presses
    var isPaused = false {
        didSet { hotKeys.values.forEach { $0.isPaused = isPaused } }
    }

    private var stores: [Action: Storable<KeyCombo>]
    private let register: (KeyCombo, @escaping () -> Void) -> HotKeyRegistration
    private var handlers: [Action: () -> Void] = [:]
    private var hotKeys: [Action: HotKeyRegistration] = [:]

    init(stores: [Action: Storable<KeyCombo>] = [.toggleApp: Persistence.toggleAppShortcut,
                                                 .record: Persistence.recordShortcut,
                                                 .passThrough: Persistence.passThroughShortcut],
         register: @escaping (KeyCombo, @escaping () -> Void) -> HotKeyRegistration = { HotKey(keyCombo: $0, keyDownHandler: $1) }) {
        self.stores = stores
        self.register = register
    }

    /// The saved shortcut for `action`, else its default
    func keyCombo(for action: Action) -> KeyCombo {
        stores[action]?.value ?? action.defaultKeyCombo
    }

    /// Registers every shortcut, each calling its handler when pressed anywhere in the system
    func start(handlers: [Action: () -> Void]) {
        self.handlers = handlers
        Action.allCases.forEach(registerHotKey)
    }

    /// Saves `keyCombo` (`nil` restores the default) for `action` and re-registers it.
    /// Returns `false`, changing nothing, when another action already uses that combination.
    @discardableResult
    func setKeyCombo(_ keyCombo: KeyCombo?, for action: Action) -> Bool {
        let keyCombo = keyCombo ?? action.defaultKeyCombo
        let isTaken = Action.allCases.contains { $0 != action && self.keyCombo(for: $0) == keyCombo }
        guard !isTaken else { return false }

        stores[action]?.value = keyCombo
        registerHotKey(action)
        shortcutChanged.send(action)
        return true
    }

    /// Puts every shortcut back to its default
    func restoreDefaults() {
        Action.allCases.forEach { stores[$0]?.value = nil }
        // Release them all before registering, since the user may have swapped combinations
        hotKeys.removeAll()
        Action.allCases.forEach {
            registerHotKey($0)
            shortcutChanged.send($0)
        }
    }

    private func registerHotKey(_ action: Action) {
        // Release the old hotkey first: the system refuses a second registration of the same combination
        hotKeys[action] = nil
        guard let handler = handlers[action] else { return }
        let hotKey = register(keyCombo(for: action), handler)
        hotKey.isPaused = isPaused
        hotKeys[action] = hotKey
    }
}
