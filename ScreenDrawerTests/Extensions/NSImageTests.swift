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

final class NSImageTests: XCTestCase {

    private func solidImage(width: CGFloat, height: CGFloat) -> NSImage {
        NSImage(cgImage: bMakeImage(width: Int(width), height: Int(height)), size: NSSize(width: width, height: height))
    }

    func test_rotate_90_swapsWidthAndHeight() {
        let rotated = solidImage(width: 20, height: 10).imageRotatedByDegreess(degrees: 90)
        XCTAssertEqual(rotated.size.width, 10, accuracy: 0.001)
        XCTAssertEqual(rotated.size.height, 20, accuracy: 0.001)
    }

    func test_rotate_0_keepsSize() {
        let rotated = solidImage(width: 20, height: 10).imageRotatedByDegreess(degrees: 0)
        XCTAssertEqual(rotated.size.width, 20, accuracy: 0.001)
        XCTAssertEqual(rotated.size.height, 10, accuracy: 0.001)
    }

    func test_rotate_45_growsToBoundingBox_andDrawsImageInTheCenter() throws {
        let rotated = solidImage(width: 10, height: 10).imageRotatedByDegreess(degrees: 45)
        XCTAssertEqual(rotated.size.width, 10 * 2.0.squareRoot(), accuracy: 0.001)
        XCTAssertEqual(rotated.size.height, 10 * 2.0.squareRoot(), accuracy: 0.001)

        let rep = try XCTUnwrap(rotated.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        let center = try XCTUnwrap(rep.colorAt(x: rep.pixelsWide / 2, y: rep.pixelsHigh / 2))
        XCTAssertEqual(center.alphaComponent, 1, accuracy: 0.01)
        XCTAssertGreaterThan(center.redComponent, 0.9)
        let corner = try XCTUnwrap(rep.colorAt(x: 0, y: 0))
        XCTAssertEqual(corner.alphaComponent, 0, accuracy: 0.01)
    }
}
