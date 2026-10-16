//
//  CopyTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class CopyTests: XCTestCase {

    private func table(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Copy")
    }

    func test_copy_knownKey_returnsLocalizedValueFromCopyTable() {
        XCTAssertEqual(Copy("color.red"), table("color.red"))
        XCTAssertNotEqual(Copy("color.red"), "color.red")
    }

    func test_copy_unknownKey_returnsKey() {
        XCTAssertEqual(Copy("no.such.key.for.tests"), "no.such.key.for.tests")
    }

    func test_copyFormat_substitutesArgumentsInOrder() {
        let format = table("about.version")
        XCTAssertEqual(Copy("about.version", "2.0", "15"), String(format: format, "2.0", "15"))
        XCTAssertTrue(Copy("about.version", "2.0", "15").contains("2.0"))
        XCTAssertTrue(Copy("about.version", "2.0", "15").contains("15"))
    }

    func test_copyFormat_unknownKey_returnsKey() {
        XCTAssertEqual(Copy("no.such.format.key", "x"), "no.such.format.key")
    }
}
