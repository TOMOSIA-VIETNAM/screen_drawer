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
