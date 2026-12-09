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
