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

final class CacheTests: XCTestCase {

    func test_subscript_missingKey_isNil() {
        let cache = Cache<String, Int>()
        XCTAssertNil(cache["a"])
    }

    func test_subscript_storesPerKey_andOverwrites() {
        let cache = Cache<String, Int>()
        cache["a"] = 1
        cache["b"] = 2
        cache["a"] = 3
        XCTAssertEqual(cache["a"], 3)
        XCTAssertEqual(cache["b"], 2)
    }

    func test_subscript_setNil_removes() {
        let cache = Cache<String, Int>()
        cache["a"] = 1
        cache["a"] = nil
        XCTAssertNil(cache["a"])
    }
}
