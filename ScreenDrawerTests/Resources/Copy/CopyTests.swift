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

final class CopyTests: XCTestCase {

    private func table(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Copy")
    }

    func test_copy_knownKey_returnsLocalizedValueFromCopyTable() {
        XCTAssertEqual(Copy("color.red"), table("color.red"))
        XCTAssertNotEqual(Copy("color.red"), "color.red")
    }

    func test_copy_unknownKey_returnsKey() {
        XCTAssertEqual(Copy("no.such.key.for.tests"), "no.such.key.for.tests")
    }

    func test_copyFormat_substitutesArgumentsInOrder() {
        let format = table("about.version")
        XCTAssertEqual(Copy("about.version", "2.0", "15"), String(format: format, "2.0", "15"))
        XCTAssertTrue(Copy("about.version", "2.0", "15").contains("2.0"))
        XCTAssertTrue(Copy("about.version", "2.0", "15").contains("15"))
    }

    func test_copyFormat_unknownKey_returnsKey() {
        XCTAssertEqual(Copy("no.such.format.key", "x"), "no.such.format.key")
    }
}
