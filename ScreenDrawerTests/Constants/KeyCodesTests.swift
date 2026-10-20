//
//  KeyCodesTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class KeyCodesTests: XCTestCase {

    // Virtual key codes of an ANSI keyboard (Carbon `kVK_*` values)
    func test_keyCodes_matchPhysicalKeys() {
        XCTAssertEqual([KeyCodes.color1, KeyCodes.color2, KeyCodes.color3, KeyCodes.color4, KeyCodes.color5],
                       [0x12, 0x13, 0x14, 0x15, 0x17])
        XCTAssertEqual(KeyCodes.escape, 0x35)
        XCTAssertEqual(KeyCodes.slash, 0x2C)
        XCTAssertEqual(KeyCodes.backspace, 0x33)
        XCTAssertEqual(KeyCodes.space, 0x31)
        XCTAssertEqual(KeyCodes.tab, 0x30)
        XCTAssertEqual([KeyCodes.charL, KeyCodes.charA, KeyCodes.charR, KeyCodes.charC, KeyCodes.charT],
                       [0x25, 0x00, 0x0F, 0x08, 0x11])
    }

    func test_allCases_listsHandledKeys_withoutTab() {
        XCTAssertEqual(KeyCodes.allCases, [
            KeyCodes.color1, KeyCodes.color2, KeyCodes.color3, KeyCodes.color4, KeyCodes.color5,
            KeyCodes.escape, KeyCodes.slash, KeyCodes.backspace, KeyCodes.space,
            KeyCodes.charL, KeyCodes.charA, KeyCodes.charR, KeyCodes.charC, KeyCodes.charT,
        ])
        XCTAssertEqual(Set(KeyCodes.allCases).count, KeyCodes.allCases.count)
        XCTAssertFalse(KeyCodes.allCases.contains(KeyCodes.tab))
    }
}
