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

extension DispatchQueue {
    private static let backgroundKey = DispatchSpecificKey<Void>()

    static let background: DispatchQueue = {
        let queue = DispatchQueue(label: "the-background")
        queue.setSpecific(key: backgroundKey, value: ())
        return queue
    }()

    // `OperationQueue.current` is nil on a plain dispatch queue, so tag the queue instead
    static var isBackground: Bool {
        return DispatchQueue.getSpecific(key: backgroundKey) != nil
    }

    static var isMain: Bool {
        return OperationQueue.current?.underlyingQueue == DispatchQueue.main
    }
}

protocol AsyncFunctions: AnyObject { }

extension AsyncFunctions {

    func async(_ code: @escaping () -> ()) {

        if DispatchQueue.isBackground {
            code()
        } else {
            DispatchQueue.background.async(execute: code)
        }
    }

    func async(_ code: @escaping (Self) -> ()) {
        if DispatchQueue.isBackground {
            code(self)
        } else {
            DispatchQueue.background.async { [weak self] in
                guard let self = self else { return }
                code(self)
            }
        }
    }

    func main(_ code: @escaping () -> ()) {
        if DispatchQueue.isMain {
            code()
        } else {
            DispatchQueue.main.async(execute: code)
        }
    }

    func main(_ code: @escaping (Self) -> ()) {
        if DispatchQueue.isMain {
            code(self)
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                code(self)
            }
        }
    }

}
