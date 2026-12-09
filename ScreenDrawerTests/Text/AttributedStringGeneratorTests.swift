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

private struct PlainGenerator: AttributedStringGenerator {
    let attributedString: NSAttributedString
}

final class AttributedStringGeneratorTests: XCTestCase {

    func test_defaultAttributes_areEmpty() {
        XCTAssertTrue(PlainGenerator(attributedString: NSAttributedString(string: "x")).attributes.isEmpty)
    }

    func test_plus_concatenatesStrings_keepingEachOnesAttributes() {
        let a = Text("ab").color(.red)
        let b = Text("cd").color(.blue)
        let result = (a + b).attributedString
        XCTAssertEqual(result.string, "abcd")
        XCTAssertEqual(result.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor, .red)
        XCTAssertEqual(result.attribute(.foregroundColor, at: 3, effectiveRange: nil) as? NSColor, .blue)
    }

    func test_plus_mergesAttributes_rightSideWins() {
        let url = URL(string: "https://example.com")!
        let a = Text("a").color(.red).link(url)
        let b = Text("b").color(.blue)
        let merged = (a + b).attributes
        XCTAssertEqual(merged[.foregroundColor] as? NSColor, .blue)
        XCTAssertEqual(merged[.link] as? URL, url)
    }

    func test_plus_withPlainGenerator_keepsLeftAttributes() {
        let a = Text("a").color(.green)
        let merged = (a + PlainGenerator(attributedString: NSAttributedString(string: "b"))).attributes
        XCTAssertEqual(merged[.foregroundColor] as? NSColor, .green)
    }
}
