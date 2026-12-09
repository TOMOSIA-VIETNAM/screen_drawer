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

final class KeyCodesTests: XCTestCase {

    // Virtual key codes of an ANSI keyboard (Carbon `kVK_*` values)
    func test_keyCodes_matchPhysicalKeys() {
        XCTAssertEqual([KeyCodes.color1, KeyCodes.color2, KeyCodes.color3, KeyCodes.color4, KeyCodes.color5],
                       [0x12, 0x13, 0x14, 0x15, 0x17])
        XCTAssertEqual(KeyCodes.escape, 0x35)
        XCTAssertEqual(KeyCodes.slash, 0x2C)
        XCTAssertEqual(KeyCodes.backspace, 0x33)
        XCTAssertEqual(KeyCodes.space, 0x31)
        XCTAssertEqual(KeyCodes.tab, 0x30)
        XCTAssertEqual([KeyCodes.charL, KeyCodes.charA, KeyCodes.charR, KeyCodes.charC, KeyCodes.charT, KeyCodes.charH, KeyCodes.charB],
                       [0x25, 0x00, 0x0F, 0x08, 0x11, 0x04, 0x0B])
    }

    func test_allCases_listsHandledKeys_withoutTab() {
        XCTAssertEqual(KeyCodes.allCases, [
            KeyCodes.color1, KeyCodes.color2, KeyCodes.color3, KeyCodes.color4, KeyCodes.color5,
            KeyCodes.escape, KeyCodes.slash, KeyCodes.backspace, KeyCodes.space,
            KeyCodes.charL, KeyCodes.charA, KeyCodes.charR, KeyCodes.charC, KeyCodes.charT, KeyCodes.charH, KeyCodes.charB,
        ])
        XCTAssertEqual(Set(KeyCodes.allCases).count, KeyCodes.allCases.count)
        XCTAssertFalse(KeyCodes.allCases.contains(KeyCodes.tab))
    }
}
