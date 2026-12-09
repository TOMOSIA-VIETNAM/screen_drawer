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

private struct DelegateTestError: Error { }

final class DelegateTests: XCTestCase {

    func test_execute_withoutAction_returnsDefault() {
        let delegate = Delegate<Int, String>("default")
        XCTAssertEqual(delegate.execute(1), "default")
    }

    func test_execute_returnsActionResult_withArguments() {
        let delegate = Delegate<Int, String>("default")
        delegate.action = { "got \($0)" }
        XCTAssertEqual(delegate.execute(3), "got 3")
    }

    func test_execute_throwingAction_returnsDefault() {
        let delegate = Delegate<Int, Bool>(false)
        delegate.action = { _ in throw DelegateTestError() }
        XCTAssertFalse(delegate.execute(1))
    }
}
