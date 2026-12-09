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

final class Delegate<Arguments, ReturnValue> {

    typealias Closure = ((Arguments) throws -> ReturnValue)

    private let defaultValue: ReturnValue
    var action: Closure

    init(_ defaultValue: ReturnValue) {
        self.defaultValue = defaultValue
        self.action = { _ in return defaultValue }
    }

    func execute(_ args: Arguments) -> ReturnValue {
        guard let returnValue = try? action(args) else { return defaultValue }
        return returnValue
    }

}
