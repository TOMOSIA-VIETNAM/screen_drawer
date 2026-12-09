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

final class RenderableBlurTests: XCTestCase {
    private func makeSnapshot(red: CGFloat) -> CGImage {
        let context = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(red: red, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        return context.makeImage()!
    }

    /// Renders `blur` into a 100x100 bitmap and returns the pixel at (x, y) counted from the bottom-left
    private func renderedPixel(of blur: RenderableBlur, x: Int, y: Int) throws -> NSColor {
        let rep = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 100, pixelsHigh: 100, bitsPerSample: 8,
                                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        blur.render()
        NSGraphicsContext.restoreGraphicsState()
        // Bitmap rows run top to bottom
        return try XCTUnwrap(rep.colorAt(x: x, y: 99 - y)?.usingColorSpace(.deviceRGB))
    }

    func test_actionName() {
        XCTAssertEqual(RenderableBlur(origin: .zero).actionName, Copy("renderable.type.blur"))
    }

    func test_mouseMoved_buildsRectFromOriginToPoint() {
        let blur = RenderableBlur(origin: CGPoint(x: 10, y: 20))
        blur.mouseMoved(to: CGPoint(x: 60, y: 80))
        XCTAssertEqual(blur.path.bounds, CGRect(x: 10, y: 20, width: 50, height: 60))
    }

    func test_translate_movesOriginSoLaterDragsStayAnchored() {
        let blur = RenderableBlur(origin: CGPoint(x: 10, y: 20))
        blur.mouseMoved(to: CGPoint(x: 60, y: 80))

        blur.translate(by: CGPoint(x: 5, y: 5))
        blur.mouseMoved(to: CGPoint(x: 100, y: 100))

        XCTAssertEqual(blur.path.bounds, CGRect(x: 15, y: 25, width: 85, height: 75))
    }

    func test_render_beforeFirstDrag_drawsNothingAndDoesNotRaise() throws {
        // Right after mouse down the path is still empty; reading its bounds would raise and take the app down
        let blur = RenderableBlur(origin: CGPoint(x: 20, y: 20))
        XCTAssertEqual(try renderedPixel(of: blur, x: 20, y: 20).alphaComponent, 0, accuracy: 0.01)

        blur.isUnavailable = true
        XCTAssertEqual(try renderedPixel(of: blur, x: 20, y: 20).alphaComponent, 0, accuracy: 0.01)
    }

    func test_render_withSnapshot_paintsItInsideTheRectOnly() throws {
        let blur = RenderableBlur(origin: CGPoint(x: 20, y: 20))
        blur.mouseMoved(to: CGPoint(x: 60, y: 60))
        blur.snapshot = makeSnapshot(red: 1)

        let inside = try renderedPixel(of: blur, x: 40, y: 40)
        let outside = try renderedPixel(of: blur, x: 80, y: 80)

        XCTAssertEqual(inside.redComponent, 1, accuracy: 0.01)
        XCTAssertEqual(inside.alphaComponent, 1, accuracy: 0.01)
        XCTAssertEqual(outside.alphaComponent, 0, accuracy: 0.01)
    }

    func test_render_unavailable_coversAreaWithOpaqueColor() throws {
        let blur = RenderableBlur(origin: CGPoint(x: 20, y: 20))
        blur.mouseMoved(to: CGPoint(x: 60, y: 60))
        blur.isUnavailable = true

        XCTAssertEqual(try renderedPixel(of: blur, x: 40, y: 40).alphaComponent, 1, accuracy: 0.01)
    }

    func test_render_whileDrawing_showsTranslucentPreview() throws {
        let blur = RenderableBlur(origin: CGPoint(x: 20, y: 20))
        blur.mouseMoved(to: CGPoint(x: 60, y: 60))

        let pixel = try renderedPixel(of: blur, x: 40, y: 40)
        XCTAssertGreaterThan(pixel.alphaComponent, 0)
        XCTAssertLessThan(pixel.alphaComponent, 1)
    }
}
