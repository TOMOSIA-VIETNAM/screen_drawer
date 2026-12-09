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

final class PixelatorTests: XCTestCase {
    /// A `size` x `size` picture whose red channel runs from 0 to 255 left to right: every column is different.
    private func makeGradient(size: Int) -> CGImage {
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        for x in 0..<size {
            context.setFillColor(red: CGFloat(x) / CGFloat(size - 1), green: 0, blue: 0, alpha: 1)
            context.fill(CGRect(x: x, y: 0, width: 1, height: size))
        }
        return context.makeImage()!
    }

    private func redValue(of image: CGImage, x: Int, y: Int) -> UInt8 {
        NSBitmapImageRep(cgImage: image).bitmapData![(y * image.width + x) * 4]
    }

    func test_pixelate_keepsSize() throws {
        let output = try XCTUnwrap(Pixelator.pixelate(makeGradient(size: 64), blockSize: 16))
        XCTAssertEqual(output.width, 64)
        XCTAssertEqual(output.height, 64)
    }

    func test_pixelate_flattensEachBlock() throws {
        let source = makeGradient(size: 64)
        let output = try XCTUnwrap(Pixelator.pixelate(source, blockSize: 16))

        // Inside one 16px block the columns used to differ; now they match
        XCTAssertNotEqual(redValue(of: source, x: 17, y: 5), redValue(of: source, x: 30, y: 5))
        XCTAssertEqual(redValue(of: output, x: 17, y: 5), redValue(of: output, x: 30, y: 5))
        // ...while different blocks keep different colours
        XCTAssertNotEqual(redValue(of: output, x: 5, y: 5), redValue(of: output, x: 58, y: 5))
    }

    func test_pixelate_capturing_scalesBlocksToThePictureResolution() throws {
        // A 2x capture of 32pt is 64px wide: blocks are 10pt, i.e. 20px
        let source = makeGradient(size: 64)
        let output = try XCTUnwrap(Pixelator.pixelate(source, capturing: CGSize(width: 32, height: 32)))

        XCTAssertEqual(redValue(of: output, x: 21, y: 5), redValue(of: output, x: 38, y: 5))
    }

    func test_pixelate_capturing_zeroWidth_stillProducesPicture() {
        XCTAssertNotNil(Pixelator.pixelate(makeGradient(size: 16), capturing: .zero))
    }
}
