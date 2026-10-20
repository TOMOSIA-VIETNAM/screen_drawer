//
//  NSDateFormatter+ExtensionTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NSDateFormatterExtensionTests: XCTestCase {

    /// 2024-06-15 12:34:56 UTC, a whole second (the format has no sub-second part)
    private let date = Date(timeIntervalSince1970: 1_718_454_896)

    /// The extension formats with the current locale and time zone, like any default `DateFormatter`
    private func expected(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd 'at' hh.mm.ss a"
        return formatter.string(from: date)
    }

    func test_as_screenshot_usesScreenshotFormat() {
        XCTAssertEqual(date.as(.screenshot), expected(date))
        XCTAssertTrue(date.as(.screenshot).contains(" at "))
    }

    func test_from_formattedString_roundTrips() {
        XCTAssertEqual(Date.from(string: date.as(.screenshot), format: .screenshot), date)
    }

    func test_from_nil_returnsNil() {
        XCTAssertNil(Date.from(string: nil, format: .screenshot))
    }

    func test_from_unparsableString_returnsNil() {
        XCTAssertNil(Date.from(string: "not a date", format: .screenshot))
    }
}
