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
