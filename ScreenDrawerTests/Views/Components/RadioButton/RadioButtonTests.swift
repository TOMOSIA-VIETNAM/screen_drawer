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

/// Records which hooks `RadioButton` calls.
private final class ERecordingRadioButton: RadioButton<Int> {
    var calls: [String] = []
    override func setup() { calls.append("setup") }
    override func styleNormal() { calls.append("normal") }
    override func styleHover() { calls.append("hover") }
    override func styleSelected() { calls.append("selected") }
}

final class RadioButtonTests: XCTestCase {
    func test_init_storesItemAndTitle_borderless() {
        let button = ERecordingRadioButton(item: 7, title: "Seven")

        XCTAssertEqual(button.representedItem, 7)
        XCTAssertEqual(button.attributedTitle.string, "Seven")
        XCTAssertFalse(button.isBordered)
        XCTAssertEqual(button.radioState, .normal)
    }

    func test_init_defaultTitle_isEmpty() {
        let button = ERecordingRadioButton(item: 1)

        XCTAssertEqual(button.attributedTitle.string, "")
    }

    func test_init_runsSetupThenNormalStyle() {
        let button = ERecordingRadioButton(item: 1)

        XCTAssertEqual(button.calls, ["setup", "normal"])
    }

    func test_radioState_change_appliesMatchingStyle() {
        let button = ERecordingRadioButton(item: 1)
        button.calls = []

        button.radioState = .hover
        button.radioState = .selected
        button.radioState = .normal

        XCTAssertEqual(button.calls, ["hover", "selected", "normal"])
    }
}
