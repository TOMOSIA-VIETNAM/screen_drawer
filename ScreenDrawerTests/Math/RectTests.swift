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

final class RectTests: XCTestCase {

    private let start = NSPoint(x: 10, y: 10)
    private let expected = NSRect(x: 5, y: 5, width: 5, height: 5)

    func test_from_endInEachQuadrant_normalisesRect() {
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 15, y: 15)), NSRect(x: 10, y: 10, width: 5, height: 5))
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 5, y: 15)), NSRect(x: 5, y: 10, width: 5, height: 5))
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 5, y: 5)), expected)
        assertEqual(NSRect.from(start: start, diagonallyOpposite: NSPoint(x: 15, y: 5)), NSRect(x: 10, y: 5, width: 5, height: 5))
    }

    func test_from_samePoint_isEmptyRectAtPoint() {
        assertEqual(NSRect.from(start: start, diagonallyOpposite: start), NSRect(x: 10, y: 10, width: 0, height: 0))
    }
}
