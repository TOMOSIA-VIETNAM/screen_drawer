//
//  ColorsTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class ColorsTests: XCTestCase {

    func test_namedColors_comeFromTheAssetCatalogEntryOfTheSameName() {
        let colors: [(NSColor, String)] = [
            (.lightText, "lightText"), (.greyText, "greyText"), (.purpleText, "purpleText"),
            (.mintButton, "mintButton"), (.blueText, "blueText"), (.blackText, "blackText"),
            (.backgroundMenu, "backgroundMenu"), (.greyBackground, "greyBackground"),
        ]
        for (color, name) in colors {
            XCTAssertEqual(color.type, .catalog, name)
            XCTAssertEqual(color.colorNameComponent, name)
        }
    }
}
