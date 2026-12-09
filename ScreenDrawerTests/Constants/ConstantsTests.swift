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

final class ConstantsTests: XCTestCase {

    func test_brushWidths_defaultWithinRange() {
        XCTAssertEqual(Constants.minWidthBrush, 1)
        XCTAssertEqual(Constants.maxWidthBrush, 10)
        XCTAssertEqual(Constants.brushWidth, 3)
        XCTAssertTrue((Constants.minWidthBrush...Constants.maxWidthBrush).contains(Constants.brushWidth))
    }

    func test_toolbarAndTextDefaults() {
        XCTAssertEqual(Constants.toolbarCornerRadius, 12)
        XCTAssertEqual(Constants.defaultFontSize, 20)
        XCTAssertEqual(Constants.defaultFilenamePrefix, "ScreenDraw")
        XCTAssertEqual(Constants.defaultFontFamily, .sfProDisplay)
    }

    func test_textSizes_areAscendingUnique_andContainDefault() {
        XCTAssertEqual(Constants.textSizes, [20, 25, 30, 35, 40, 45, 50, 65, 70, 85, 90, 100])
        XCTAssertEqual(Constants.textSizes, Array(Set(Constants.textSizes)).sorted())
        XCTAssertTrue(Constants.textSizes.contains(Constants.defaultFontSize))
    }

    func test_colors_areFiveInKeyOrder_withLocalizedNames() {
        XCTAssertEqual(Constants.colors.map { $0.color }, [.systemRed, .systemYellow, .systemGreen, .systemBlue, .systemPurple])
        XCTAssertEqual(Constants.colors.map { $0.name }, ["color.red", "color.yellow", "color.green", "color.blue", "color.purple"])
        for entry in Constants.colors {
            XCTAssertNotEqual(Copy(entry.name), entry.name, "\(entry.name) is missing from Copy.strings")
        }
    }
}
