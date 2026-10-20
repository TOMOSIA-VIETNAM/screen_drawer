//
//  RadioButtonTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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
