//
//  TextAlignmentRadioButtonTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class TextAlignmentRadioButtonTests: XCTestCase {
    private let normalIcons: [TextAlignment: String] = [
        .left: "iconTextLeft", .center: "iconTextCenter", .right: "iconTextRight",
    ]
    private let selectedIcons: [TextAlignment: String] = [
        .left: "iconTextLeftSelected", .center: "iconTextCenterSelected", .right: "iconTextRightSelected",
    ]

    private func iconName(_ button: TextAlignmentRadioButton) -> String? {
        let imageView = button.subviews.compactMap { $0 as? NSImageView }.first
        return imageView?.image?.name()
    }

    func test_setup_showsNormalIcon_insetBy5() {
        for alignment in TextAlignment.allCases {
            let button = TextAlignmentRadioButton(item: alignment, title: "")

            XCTAssertEqual(iconName(button), normalIcons[alignment], "\(alignment)")
        }
        let button = TextAlignmentRadioButton(item: .left, title: "")
        let imageView = button.subviews.compactMap { $0 as? NSImageView }.first
        let insets = button.constraints.filter { $0.firstItem === imageView || $0.secondItem === imageView }
        XCTAssertEqual(insets.count, 4)
        XCTAssertEqual(Set(insets.map { abs($0.constant) }), [5])
    }

    func test_layout_usesSmallSquareCorners() {
        let button = TextAlignmentRadioButton(item: .center, title: "")
        button.frame = NSRect(x: 0, y: 0, width: 35, height: 35)

        button.layout()

        XCTAssertEqual(button.layer?.cornerRadius, 3)
    }

    func test_normal_clearBackground_normalIcon() {
        let button = TextAlignmentRadioButton(item: .right, title: "")
        button.radioState = .selected

        button.radioState = .normal

        XCTAssertEqual(iconName(button), "iconTextRight")
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.clear.cgColor)
    }

    func test_hover_translucentBackground_normalIcon() {
        for alignment in TextAlignment.allCases {
            let button = TextAlignmentRadioButton(item: alignment, title: "")

            button.radioState = .hover

            XCTAssertEqual(iconName(button), normalIcons[alignment], "\(alignment)")
            XCTAssertEqual(button.layer?.backgroundColor,
                           Color.recommendBarBackground.withAlphaComponent(0.4).cgColor)
        }
    }

    func test_selected_solidBackground_selectedIcon() {
        for alignment in TextAlignment.allCases {
            let button = TextAlignmentRadioButton(item: alignment, title: "")

            button.radioState = .selected

            XCTAssertEqual(iconName(button), selectedIcons[alignment], "\(alignment)")
            XCTAssertEqual(button.layer?.backgroundColor, Color.recommendBarBackground.cgColor)
        }
    }
}
