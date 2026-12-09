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

final class WindowListTests: XCTestCase {

    /// `Window` stores frames flipped from Quartz (top-left origin) to AppKit (bottom-left) screen coordinates.
    private func flipped(_ rect: CGRect) -> CGRect {
        let screenTop = NSScreen.screens.first?.frame.maxY ?? 0
        return CGRect(x: rect.minX, y: screenTop - rect.maxY, width: rect.width, height: rect.height)
    }

    private func info(_ rect: CGRect, owner: String, number: Int, layer: Int = 0) -> [String: Any] {
        [
            "kCGWindowLayer": layer,
            "kCGWindowBounds": ["X": rect.minX, "Y": rect.minY, "Width": rect.width, "Height": rect.height],
            "kCGWindowOwnerName": owner,
            "kCGWindowNumber": number,
        ]
    }

    func test_window_init_flipsFrame_andKeepsNameAndNumber() {
        let rect = CGRect(x: 10, y: 20, width: 30, height: 40)
        let window = Window(frame: rect, applicationName: "Finder", refNumber: 7)
        assertEqual(window.frame, flipped(rect))
        XCTAssertEqual(window.applicationName, "Finder")
        XCTAssertEqual(window.windowNumber, 7)
    }

    func test_isCapture_caseInsensitiveExactName() {
        XCTAssertTrue(Window(frame: .zero, applicationName: "Capture", refNumber: 0).isCapture)
        XCTAssertTrue(Window(frame: .zero, applicationName: "cAPTURE", refNumber: 0).isCapture)
        XCTAssertFalse(Window(frame: .zero, applicationName: "Captures", refNumber: 0).isCapture)
        XCTAssertFalse(Window(frame: .zero, applicationName: "Finder", refNumber: 0).isCapture)
    }

    func test_all_keepsNormalLayerWindows_ofOtherApps_inOrder() {
        let a = CGRect(x: 0, y: 0, width: 100, height: 100)
        let b = CGRect(x: 50, y: 60, width: 70, height: 80)
        let list = WindowList.all(windowInfo: [
            info(a, owner: "Finder", number: 1),
            info(a, owner: "Dock", number: 2, layer: 20),
            info(a, owner: "Screen Draw", number: 3),
            info(b, owner: "Safari", number: 4),
        ])
        XCTAssertEqual(list.map { $0.applicationName }, ["Finder", "Safari"])
        XCTAssertEqual(list.map { $0.windowNumber }, [1, 4])
        assertEqual(list[1].frame, flipped(b))
    }

    func test_all_emptyInfo_isEmpty() {
        XCTAssertTrue(WindowList.all(windowInfo: []).isEmpty)
    }

    func test_windowAt_returnsFirstWindowContainingPoint() {
        let small = CGRect(x: 10, y: 10, width: 20, height: 20)
        let big = CGRect(x: 0, y: 0, width: 200, height: 200)
        let windowInfo = [info(small, owner: "Front", number: 1), info(big, owner: "Back", number: 2)]
        let inSmall = CGPoint(x: flipped(small).midX, y: flipped(small).midY)
        let onlyInBig = CGPoint(x: flipped(big).maxX - 1, y: flipped(big).midY)

        XCTAssertEqual(WindowList.window(at: inSmall, windowInfo: windowInfo)?.applicationName, "Front")
        XCTAssertEqual(WindowList.window(at: onlyInBig, windowInfo: windowInfo)?.applicationName, "Back")
        XCTAssertNil(WindowList.window(at: CGPoint(x: 5000, y: -5000), windowInfo: windowInfo))
    }

    func test_currentWindowInfo_describesWindowsWithTheKeysAllReads() {
        let windowInfo = WindowList.currentWindowInfo()
        for entry in windowInfo {
            XCTAssertNotNil(entry["kCGWindowLayer"] as? Int)
            XCTAssertNotNil(entry["kCGWindowNumber"] as? Int)
            XCTAssertNotNil(entry["kCGWindowBounds"] as? [String: Any])
        }
        XCTAssertFalse(WindowList.all().contains { $0.applicationName == "Screen Draw" })
        XCTAssertNil(WindowList.window(at: CGPoint(x: -1e7, y: -1e7)))
    }
}
