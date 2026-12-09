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

final class InteractionDisabledViewTests: XCTestCase {

    func test_hitTest_pointInside_returnsNilSoClicksPassThrough() {
        let view = InteractionDisabledView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        view.addSubview(NSView(frame: NSRect(x: 0, y: 0, width: 50, height: 50)))
        XCTAssertNil(view.hitTest(NSPoint(x: 10, y: 10)))
        XCTAssertNil(view.hitTest(NSPoint(x: 80, y: 80)))
    }
}
