//
//  ConstantsTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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
