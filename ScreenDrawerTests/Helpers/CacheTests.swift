//
//  CacheTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class CacheTests: XCTestCase {

    func test_subscript_missingKey_isNil() {
        let cache = Cache<String, Int>()
        XCTAssertNil(cache["a"])
    }

    func test_subscript_storesPerKey_andOverwrites() {
        let cache = Cache<String, Int>()
        cache["a"] = 1
        cache["b"] = 2
        cache["a"] = 3
        XCTAssertEqual(cache["a"], 3)
        XCTAssertEqual(cache["b"], 2)
    }

    func test_subscript_setNil_removes() {
        let cache = Cache<String, Int>()
        cache["a"] = 1
        cache["a"] = nil
        XCTAssertNil(cache["a"])
    }
}
