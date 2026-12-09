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

import Foundation

final class Watchable<T>: Handler<T>  {

    var value: T {
        didSet {
            // guard value != oldValue else { return }
            notifyWatchers()
        }
    }

    init(_ value: T) {
        self.value = value
    }

    override func value(_ deallocator: AnyObject?, valueHandler: @escaping ((T) -> Void)) {
        super.value(deallocator, valueHandler: valueHandler)

        // Notifer the watcher of the value immediately
        valueHandler(self.value)
    }

    private func notifyWatchers() {
        super.send(value) // call the superclass implementation
    }

    // Prefferably don't use this - set `value` instead
    override func send(_ value: T) {
        self.value = value // This will trigger the superclass implementation
    }

    /// Call to send the last event again (useful if T contains mutated objects)
    func update() {
        notifyWatchers()
    }

}
