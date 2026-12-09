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

final class ColorTests: XCTestCase {

    private func components(_ color: NSColor) -> [CGFloat] {
        let rgb = color.usingColorSpace(.deviceRGB)!
        return [rgb.redComponent, rgb.greenComponent, rgb.blueComponent, rgb.alphaComponent]
    }

    func test_recommendBarBackground_is45474BOpaque() {
        let expected: [CGFloat] = [0x45 / 255.0, 0x47 / 255.0, 0x4B / 255.0, 1]
        zip(components(Color.recommendBarBackground), expected).forEach { XCTAssertEqual($0, $1, accuracy: 0.001) }
    }
}
