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

final class URLExtensionsTests: XCTestCase {

    func test_pathByAddingTilde_homeFolder_replacesUsersAndName() {
        let url = URL(fileURLWithPath: "/Users/bob/Desktop/Screen Shots", isDirectory: true)
        XCTAssertEqual(url.pathByAddingTildeIfPossible, "~/Desktop/Screen Shots")
    }

    func test_pathByAddingTilde_homeFolderItself_isTildeSlash() {
        XCTAssertEqual(URL(fileURLWithPath: "/Users/bob", isDirectory: true).pathByAddingTildeIfPossible, "~/")
    }

    func test_pathByAddingTilde_usersFolderOnly_isNotShortened() {
        XCTAssertEqual(URL(fileURLWithPath: "/Users", isDirectory: true).pathByAddingTildeIfPossible, "/Users")
    }

    func test_pathByAddingTilde_nonASCIIFolder_isDecoded() {
        let url = URL(fileURLWithPath: "/Users/bob/Ảnh chụp/スクショ", isDirectory: true)
        XCTAssertEqual(url.pathByAddingTildeIfPossible, "~/Ảnh chụp/スクショ")
    }

    func test_pathByAddingTilde_outsideHome_keepsAbsolutePath() {
        let url = URL(fileURLWithPath: "/Volumes/Disk/Shots", isDirectory: true)
        XCTAssertEqual(url.pathByAddingTildeIfPossible, "/Volumes/Disk/Shots")
    }

    func test_pathByAddingTilde_outsideHome_keepsComponents() {
        let url = URL(fileURLWithPath: "/Volumes/Disk/Shots", isDirectory: true)
        XCTAssertTrue(url.pathByAddingTildeIfPossible.hasSuffix("Volumes/Disk/Shots"))
    }

    func test_stringLiteral_createsURL() {
        let url: URL = "https://example.com/a?b=1"
        XCTAssertEqual(url.host, "example.com")
        XCTAssertEqual(url.path, "/a")
        XCTAssertEqual(url.query, "b=1")
    }
}
