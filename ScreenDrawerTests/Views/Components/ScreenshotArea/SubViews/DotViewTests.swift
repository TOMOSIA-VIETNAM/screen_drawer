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

final class DotViewTests: XCTestCase {

    private func assertDotStyle(_ view: DotView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(view.wantsLayer, file: file, line: line)
        XCTAssertFalse(view.translatesAutoresizingMaskIntoConstraints, file: file, line: line)
        XCTAssertEqual(view.layer?.backgroundColor, NSColor.gray.cgColor, file: file, line: line)
        XCTAssertEqual(view.layer?.cornerRadius, 6, file: file, line: line)
        XCTAssertEqual(view.layer?.borderWidth, 1, file: file, line: line)
        XCTAssertEqual(view.layer?.borderColor, NSColor.white.cgColor, file: file, line: line)
        XCTAssertEqual(view.frame.size, NSSize(width: 10, height: 10), file: file, line: line)
    }

    func test_initFrame_isTenPointGreyDotWithWhiteBorder() {
        assertDotStyle(DotView(frame: NSRect(x: 3, y: 4, width: 50, height: 50)))
    }

    func test_initCoder_appliesSameStyle() throws {
        assertDotStyle(try XCTUnwrap(fDecode(DotView.self, archiving: NSView())))
    }
}
