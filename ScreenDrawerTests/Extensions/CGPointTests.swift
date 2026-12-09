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

final class CGPointTests: XCTestCase {

    func test_minus_subtractsEachAxis() {
        assertEqual(CGPoint(x: 5, y: -1) - CGPoint(x: 2, y: 3), CGPoint(x: 3, y: -4))
    }

    func test_plus_addsEachAxis() {
        assertEqual(CGPoint(x: 5, y: -1) + CGPoint(x: 2, y: 3), CGPoint(x: 7, y: 2))
    }

    func test_plusThenMinus_roundTrips() {
        let p = CGPoint(x: 1.5, y: 2.25), q = CGPoint(x: -4, y: 8)
        assertEqual(p + q - q, p)
    }
}
