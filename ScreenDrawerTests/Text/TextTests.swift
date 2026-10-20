//
//  TextTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class TextTests: XCTestCase {

    func test_defaults_areSystem12Black_noLink() {
        let text = Text("hello")
        XCTAssertEqual(text.string, "hello")
        XCTAssertEqual(text.attributes[.font] as? NSFont, .systemFont(ofSize: 12))
        XCTAssertEqual(text.attributes[.foregroundColor] as? NSColor, .black)
        XCTAssertNil(text.attributes[.link])
        XCTAssertEqual(text.attributes.count, 2)
    }

    func test_builders_setAttributes_andReturnSameInstance() {
        let text = Text("x")
        let url = URL(string: "https://example.com")!
        let result = text.font(.boldButton).color(.red).link(url)
        XCTAssertTrue(result === text)
        XCTAssertEqual(text.attributes[.font] as? NSFont, .boldButton)
        XCTAssertEqual(text.attributes[.foregroundColor] as? NSColor, .red)
        XCTAssertEqual(text.attributes[.link] as? URL, url)
    }

    func test_attributedString_appliesAttributesToWholeString() {
        let text = Text("abc").color(.blue)
        let string = text.attributedString
        var range = NSRange()
        let color = string.attribute(.foregroundColor, at: 0, effectiveRange: &range) as? NSColor
        XCTAssertEqual(string.string, "abc")
        XCTAssertEqual(color, .blue)
        XCTAssertEqual(range, NSRange(location: 0, length: 3))
        XCTAssertFalse(string is NSMutableAttributedString)
    }

    func test_initCopy_usesLocalizedString() {
        XCTAssertEqual(Text(copy: "color.green").string, Copy("color.green"))
    }

    func test_initOptional_nil_isNil_value_isText() {
        let none: String? = nil
        XCTAssertNil(Text(none))
        let some: String? = "v"
        XCTAssertEqual(Text(some)?.string, "v")
    }

    func test_composition_appendsStrings_andKeepsGivenAttributes() {
        let composition = TextComposition(NSAttributedString(string: "a"), NSAttributedString(string: "b"),
                                          [.kern: 2])
        XCTAssertEqual(composition.attributedString.string, "ab")
        XCTAssertEqual(composition.attributes[.kern] as? Int, 2)
        XCTAssertFalse(composition.attributedString is NSMutableAttributedString)
    }
}
