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

class Handler<T> {

    typealias Closure = ((T) -> Void)

    private class WeakRef {

        weak var key: AnyObject?
        let val: Closure

        init(key: AnyObject, value: @escaping Closure) {
            self.key = key
            self.val = value
        }
    }

    private var watchers: [WeakRef] = []
    private let synchronizingQueue = DispatchQueue(label: "handler-operations")

    func value(_ deallocator: AnyObject?, valueHandler: @escaping Closure) {
        guard let deallocator = deallocator else { return }

        // Append the array of watchers
        synchronizingQueue.sync {
            watchers.append(WeakRef(key: deallocator, value: valueHandler))
        }
    }

    func send(_ value: T) {

        synchronizingQueue.sync {
            // Clean up weak references
            watchers = watchers.filter({ $0.key != nil })
        }

        // Notify watchers
        self.watchers.forEach({ $0.val(value) })
    }

}

extension Handler where T == Void {

    func send() {
        send(())
    }

}
