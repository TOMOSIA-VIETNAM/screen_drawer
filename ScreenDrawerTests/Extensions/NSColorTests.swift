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

final class NSColorTests: XCTestCase {

    private func assertComponents(_ color: NSColor, _ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat,
                                  file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(color.redComponent, r, accuracy: 0.0001, file: file, line: line)
        XCTAssertEqual(color.greenComponent, g, accuracy: 0.0001, file: file, line: line)
        XCTAssertEqual(color.blueComponent, b, accuracy: 0.0001, file: file, line: line)
        XCTAssertEqual(color.alphaComponent, a, accuracy: 0.0001, file: file, line: line)
    }

    func test_rgb_withoutAlpha_isOpaque() {
        assertComponents(.rgb(red: 255, green: 0, blue: 51), 1, 0, 0.2, 1)
    }

    func test_rgb_withAlpha_keepsAlpha() {
        assertComponents(.rgb(red: 0, green: 102, blue: 255, alpha: 0.25), 0, 0.4, 1, 0.25)
    }

    func test_hex_withHash_parsesEachChannel() {
        assertComponents(.hex("#FF8000"), 1, 128.0 / 255, 0, 1)
    }

    func test_hex_withoutHash_andAlpha() {
        assertComponents(.hex("45474B", alpha: 0.7), 0x45 / 255.0, 0x47 / 255.0, 0x4B / 255.0, 0.7)
    }

    func test_hex_invalidString_isBlack() {
        assertComponents(.hex("#zzzzzz"), 0, 0, 0, 1)
    }
}
