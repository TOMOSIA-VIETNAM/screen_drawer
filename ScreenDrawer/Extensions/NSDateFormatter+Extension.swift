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

private let dateFormatter = DateFormatter()

extension Date {

    enum Format: String {
        case screenshot = "yyyy-MM-dd 'at' hh.mm.ss a"
    }

    static func from(string: String?, format: Format) -> Date? {
        guard let string = string else { return nil }
        dateFormatter.dateFormat = format.rawValue
        return dateFormatter.date(from: string)
    }

    func `as`(_ format: Format) -> String {
        dateFormatter.dateFormat = format.rawValue
        return dateFormatter.string(from: self)
    }

}
