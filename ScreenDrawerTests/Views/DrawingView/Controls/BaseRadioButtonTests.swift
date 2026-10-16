//
//  BaseRadioButtonTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

/// Gives `IconRadioButton` an icon so `updateIcon` overriding is observable.
private final class EIconButton: IconRadioButton<Int> {
    var iconUpdates = 0
    override func updateIcon() { iconUpdates += 1 }
}

final class BaseRadioButtonTests: XCTestCase {
    private func constant(_ button: NSView, _ attribute: NSLayoutConstraint.Attribute) -> CGFloat? {
        button.constraints.first { $0.firstAttribute == attribute && $0.secondItem == nil }?.constant
    }

    // MARK: BaseRadioButton

    func test_base_setup_isRoundSquareOfSide35_withoutBorder() {
        let button = BaseRadioButton<Int>(item: 1)

        XCTAssertEqual(button.side, 35)
        XCTAssertEqual(constant(button, .width), 35)
        XCTAssertEqual(constant(button, .height), 35)
        XCTAssertTrue(button.wantsLayer)
        XCTAssertEqual(button.layer?.borderWidth, 0)
    }

    func test_base_layout_cornerRadiusIsHalfTheHeight() {
        let button = BaseRadioButton<Int>(item: 1)
        button.frame = NSRect(x: 0, y: 0, width: 35, height: 30)

        button.layout()

        XCTAssertEqual(button.layer?.cornerRadius, 15)
    }

    func test_base_everyState_requestsRedraw() {
        let button = BaseRadioButton<Int>(item: 1)
        let window = eMakeWindow()
        window.contentView?.addSubview(button)
        button.frame = NSRect(x: 0, y: 0, width: 35, height: 35)
        for state in [BaseRadioButton<Int>.State.hover, .selected, .normal] {
            button.needsDisplay = false

            button.radioState = state

            XCTAssertTrue(button.needsDisplay, "\(state)")
        }
    }

    // MARK: IconRadioButton

    func test_icon_setup_addsInsetImageView_andUpdatesIcon() {
        let button = EIconButton(item: 1)

        XCTAssertTrue(button.imageView.superview === button)
        XCTAssertFalse(button.imageView.translatesAutoresizingMaskIntoConstraints)
        XCTAssertEqual(button.imageView.imageScaling, .scaleProportionallyDown)
        XCTAssertEqual(button.iconUpdates, 1)
        let insets = button.constraints.filter { $0.firstItem === button.imageView || $0.secondItem === button.imageView }
        XCTAssertEqual(insets.count, 4)
        XCTAssertEqual(Set(insets.map { abs($0.constant) }), [8])
    }

    func test_icon_baseUpdateIcon_leavesNoImage() {
        let button = IconRadioButton<Int>(item: 1)

        button.updateIcon()

        XCTAssertNil(button.imageView.image)
    }

    func test_icon_fills_followState() {
        let button = IconRadioButton<Int>(item: 1)
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.white.withAlphaComponent(0.1).cgColor)

        button.radioState = .hover
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.white.withAlphaComponent(0.25).cgColor)

        button.radioState = .selected
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.white.cgColor)

        button.radioState = .normal
        XCTAssertEqual(button.layer?.backgroundColor, button.normalFill.cgColor)
    }

    func test_icon_tintColorChange_restylesSelectedButton() {
        let button = IconRadioButton<Int>(item: 1)
        button.radioState = .selected

        button.tintColor = .systemBlue

        XCTAssertEqual(button.layer?.backgroundColor, NSColor.systemBlue.cgColor)
    }

    func test_icon_tintColorChange_keepsNormalFill() {
        let button = IconRadioButton<Int>(item: 1)

        button.tintColor = .systemBlue

        XCTAssertEqual(button.layer?.backgroundColor, button.normalFill.cgColor)
        XCTAssertEqual(button.hoverFill, NSColor.white.withAlphaComponent(0.25))
    }
}
