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

final class NSEdgeInsetExtensionTests: XCTestCase {

    func test_allEdges_setsEveryEdge() {
        let insets = NSEdgeInsets.allEdges(7.5)
        XCTAssertEqual(insets.top, 7.5)
        XCTAssertEqual(insets.left, 7.5)
        XCTAssertEqual(insets.bottom, 7.5)
        XCTAssertEqual(insets.right, 7.5)
    }

    func test_allEdges_zero() {
        let insets = NSEdgeInsets.allEdges(0)
        XCTAssertEqual([insets.top, insets.left, insets.bottom, insets.right], [0, 0, 0, 0])
    }
}
