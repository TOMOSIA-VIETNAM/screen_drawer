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

final class MenuViewTests: XCTestCase {

    private func assertToolbarStyle(_ view: NSVisualEffectView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(view.isHidden, file: file, line: line)
        XCTAssertEqual(view.material, .hudWindow, file: file, line: line)
        XCTAssertEqual(view.blendingMode, .behindWindow, file: file, line: line)
        XCTAssertEqual(view.state, .active, file: file, line: line)
        XCTAssertEqual(view.appearance?.name, .vibrantDark, file: file, line: line)
        XCTAssertTrue(view.wantsLayer, file: file, line: line)
        XCTAssertEqual(view.layer?.cornerRadius, Constants.toolbarCornerRadius, file: file, line: line)
        XCTAssertEqual(view.layer?.borderWidth, 1, file: file, line: line)
    }

    func test_initFrame_appliesToolbarStyle() {
        assertToolbarStyle(MenuView(frame: .zero))
    }

    func test_initCoder_appliesToolbarStyle() throws {
        let view = try XCTUnwrap(fDecode(MenuView.self, archiving: NSVisualEffectView()))
        assertToolbarStyle(view)
    }

    func test_applyToolbarStyle_maskIsStretchableRoundedSquare() throws {
        let view = NSVisualEffectView()
        view.applyToolbarStyle()
        let mask = try XCTUnwrap(view.maskImage)
        let radius = Constants.toolbarCornerRadius
        XCTAssertEqual(mask.size, NSSize(width: radius * 2 + 1, height: radius * 2 + 1))
        XCTAssertEqual(mask.capInsets.top, radius)
        XCTAssertEqual(mask.capInsets.left, radius)
        XCTAssertEqual(mask.capInsets.bottom, radius)
        XCTAssertEqual(mask.capInsets.right, radius)
        XCTAssertEqual(mask.resizingMode, .stretch)
    }

    func test_applyToolbarStyle_maskIsOpaqueInCentreAndClearInCorner() throws {
        let view = NSVisualEffectView()
        view.applyToolbarStyle()
        let mask = try XCTUnwrap(view.maskImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(mask.size.width), pixelsHigh: Int(mask.size.height),
                                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        mask.draw(in: NSRect(origin: .zero, size: mask.size))
        NSGraphicsContext.restoreGraphicsState()
        let centre = Int(mask.size.width) / 2
        XCTAssertEqual(rep.colorAt(x: centre, y: centre)?.alphaComponent ?? 0, 1, accuracy: 0.01)
        XCTAssertEqual(rep.colorAt(x: 0, y: 0)?.alphaComponent ?? 1, 0, accuracy: 0.01)
    }
}
