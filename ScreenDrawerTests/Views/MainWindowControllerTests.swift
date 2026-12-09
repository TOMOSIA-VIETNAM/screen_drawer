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

final class MainWindowControllerTests: XCTestCase {

    func test_windowDidLoad_floatsWindowAndKeepsItOutOfExpose() {
        let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let controller = MainWindowController(window: window)

        controller.windowDidLoad()

        XCTAssertEqual(window.level, .floating)
        XCTAssertEqual(window.collectionBehavior, .stationary)
    }

    func test_storyboardMainWindow_isFloating() {
        let controllers = NSApp.windows.compactMap { $0.windowController as? MainWindowController }
        XCTAssertFalse(controllers.isEmpty)
        controllers.forEach { XCTAssertEqual($0.window?.level, .floating) }
    }
}
