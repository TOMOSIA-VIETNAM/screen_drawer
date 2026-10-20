//
//  PersistenceSandbox.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import Foundation

/// Saves the given `qd.*` keys before a test and restores them afterwards, so running the tests
/// never overwrites the developer's own settings (the test host shares the app's defaults).
final class PersistenceSandbox {
    private let defaults = UserDefaults.standard
    private var saved: [String: Any?] = [:]

    init(keys: [String]) {
        keys.forEach { saved[$0] = defaults.object(forKey: $0) }
        keys.forEach { defaults.removeObject(forKey: $0) }
    }

    func restore() {
        for (key, value) in saved {
            if let value = value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
        }
    }
}
