//
//  MainWindowControllerTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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
