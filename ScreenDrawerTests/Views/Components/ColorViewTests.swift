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

final class ColorViewTests: XCTestCase {

    private func assertToolbarStyle(_ view: NSVisualEffectView, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(view.isHidden, file: file, line: line)
        XCTAssertEqual(view.material, .hudWindow, file: file, line: line)
        XCTAssertEqual(view.blendingMode, .behindWindow, file: file, line: line)
        XCTAssertEqual(view.state, .active, file: file, line: line)
        XCTAssertEqual(view.appearance?.name, .vibrantDark, file: file, line: line)
        XCTAssertEqual(view.layer?.cornerRadius, Constants.toolbarCornerRadius, file: file, line: line)
        XCTAssertEqual(view.layer?.borderWidth, 1, file: file, line: line)
        XCTAssertNotNil(view.maskImage, file: file, line: line)
    }

    func test_initFrame_appliesToolbarStyle() {
        assertToolbarStyle(ColorView(frame: .zero))
    }

    func test_initCoder_appliesToolbarStyle() throws {
        let view = try XCTUnwrap(fDecode(ColorView.self, archiving: NSVisualEffectView()))
        assertToolbarStyle(view)
    }
}
