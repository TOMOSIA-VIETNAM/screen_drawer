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
