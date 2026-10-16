//
//  URL+ExtensionsTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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
