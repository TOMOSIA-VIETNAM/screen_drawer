//
//  AttributedStringGeneratorTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

private struct PlainGenerator: AttributedStringGenerator {
    let attributedString: NSAttributedString
}

final class AttributedStringGeneratorTests: XCTestCase {

    func test_defaultAttributes_areEmpty() {
        XCTAssertTrue(PlainGenerator(attributedString: NSAttributedString(string: "x")).attributes.isEmpty)
    }

    func test_plus_concatenatesStrings_keepingEachOnesAttributes() {
        let a = Text("ab").color(.red)
        let b = Text("cd").color(.blue)
        let result = (a + b).attributedString
        XCTAssertEqual(result.string, "abcd")
        XCTAssertEqual(result.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor, .red)
        XCTAssertEqual(result.attribute(.foregroundColor, at: 3, effectiveRange: nil) as? NSColor, .blue)
    }

    func test_plus_mergesAttributes_rightSideWins() {
        let url = URL(string: "https://example.com")!
        let a = Text("a").color(.red).link(url)
        let b = Text("b").color(.blue)
        let merged = (a + b).attributes
        XCTAssertEqual(merged[.foregroundColor] as? NSColor, .blue)
        XCTAssertEqual(merged[.link] as? URL, url)
    }

    func test_plus_withPlainGenerator_keepsLeftAttributes() {
        let a = Text("a").color(.green)
        let merged = (a + PlainGenerator(attributedString: NSAttributedString(string: "b"))).attributes
        XCTAssertEqual(merged[.foregroundColor] as? NSColor, .green)
    }
}
