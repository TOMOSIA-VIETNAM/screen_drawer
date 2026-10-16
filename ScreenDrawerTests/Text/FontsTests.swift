//
//  FontsTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class FontsTests: XCTestCase {

    private func weight(_ font: NSFont) -> CGFloat {
        let traits = font.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
        return traits?[.weight] as? CGFloat ?? 0
    }

    func test_appFonts_sizesAndWeights() {
        let fonts: [(NSFont, CGFloat, NSFont.Weight)] = [
            (.boldButton, 14, .bold), (.title, 28, .medium), (.light, 18, .light),
            (.regular, 18, .regular), (.small, 14, .regular),
        ]
        for (font, size, expectedWeight) in fonts {
            XCTAssertEqual(font.pointSize, size)
            XCTAssertEqual(weight(font), expectedWeight.rawValue, accuracy: 0.01, font.fontName)
        }
    }
}
