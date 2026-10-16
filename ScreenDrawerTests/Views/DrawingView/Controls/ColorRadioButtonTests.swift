//
//  ColorRadioButtonTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class ColorRadioButtonTests: XCTestCase {
    private func constant(_ view: NSView, _ attribute: NSLayoutConstraint.Attribute, in owner: NSView) -> CGFloat? {
        owner.constraints.first { $0.firstItem === view && $0.firstAttribute == attribute && $0.secondItem == nil }?.constant
    }

    func test_setup_isSmallSwatchOfItsColor_withCenteredTick() {
        let button = ColorRadioButton(item: .systemGreen, title: "")

        XCTAssertEqual(button.side, 20)
        XCTAssertEqual(constant(button, .width, in: button), 20)
        XCTAssertEqual(constant(button, .height, in: button), 20)
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.systemGreen.cgColor)
        XCTAssertTrue(button.tickImageView.superview === button)
        XCTAssertNotNil(button.tickImageView.image)
        XCTAssertEqual(constant(button.tickImageView, .width, in: button.tickImageView), 15)
        XCTAssertEqual(constant(button.tickImageView, .height, in: button.tickImageView), 15)
        let centering = button.constraints.filter { $0.firstItem === button.tickImageView }.map { $0.firstAttribute }
        XCTAssertEqual(Set(centering), [.centerX, .centerY])
    }

    func test_normal_hidesTick_noBorder() {
        let button = ColorRadioButton(item: .systemRed, title: "")
        button.radioState = .hover

        button.radioState = .normal

        XCTAssertTrue(button.tickImageView.isHidden)
        XCTAssertEqual(button.layer?.borderWidth, 0)
    }

    func test_hover_showsWhiteBorder_noTick() {
        let button = ColorRadioButton(item: .systemRed, title: "")

        button.radioState = .hover

        XCTAssertTrue(button.tickImageView.isHidden)
        XCTAssertEqual(button.layer?.borderWidth, 2)
        XCTAssertEqual(button.layer?.borderColor, NSColor.white.withAlphaComponent(0.8).cgColor)
    }

    func test_selected_showsTick_noBorder() {
        let button = ColorRadioButton(item: .systemRed, title: "")
        button.radioState = .hover

        button.radioState = .selected

        XCTAssertFalse(button.tickImageView.isHidden)
        XCTAssertEqual(button.layer?.borderWidth, 0)
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.systemRed.cgColor)
    }
}
