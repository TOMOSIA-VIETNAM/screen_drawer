//
//  GeneralTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class GeneralTests: XCTestCase {

    func test_log_prefixesWhiteIconAndFileName_andJoinsItems() {
        let output = aCaptureStdout { Log("a", 1, file: "/x/y/Some.swift") }
        XCTAssertEqual(output, "⚪️ [Some] a 1\n")
    }

    func test_log_highlighted_usesBlueIcon() {
        let output = aCaptureStdout { Log("hi", highlighted: true, file: "Other.swift") }
        XCTAssertEqual(output, "🔵 [Other] hi\n")
    }

    func test_log_noItems_printsOnlyPrefix() {
        let output = aCaptureStdout { Log(file: "/a/Empty.swift") }
        XCTAssertEqual(output, "⚪️ [Empty]\n")
    }

    func test_logError_usesRedIcon() {
        let output = aCaptureStdout { LogError("bad", 2, file: "/p/Failing.swift") }
        XCTAssertEqual(output, "🔴 [Failing] bad 2\n")
    }

    func test_log_fileWithoutDirectory_usesWholeName() {
        let output = aCaptureStdout { Log("x", file: "Bare.swift") }
        XCTAssertEqual(output, "⚪️ [Bare] x\n")
    }

    func test_log_defaultFile_isCallersFile() {
        let output = aCaptureStdout { Log("x") }
        XCTAssertEqual(output, "⚪️ [GeneralTests] x\n")
    }
}
