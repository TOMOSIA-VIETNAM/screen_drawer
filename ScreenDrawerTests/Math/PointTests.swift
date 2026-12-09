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

import XCTest
@testable import Screen_Draw

final class PointTests: XCTestCase {

    func test_offset_addsBothAxes() {
        assertEqual(NSPoint(x: 1, y: 2).offset(x: 3, y: -4), NSPoint(x: 4, y: -2))
    }

    func test_offset_defaults_keepPoint() {
        assertEqual(NSPoint(x: 1, y: 2).offset(), NSPoint(x: 1, y: 2))
        assertEqual(NSPoint(x: 1, y: 2).offset(y: 1), NSPoint(x: 1, y: 3))
    }
}
