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

final class TransparentWindowTests: XCTestCase {

    private final class ToolbarItems: NSObject, NSToolbarDelegate {
        static let identifier = NSToolbarItem.Identifier("test.item")

        func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
                     willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.menuFormRepresentation = NSMenuItem(title: "Item", action: nil, keyEquivalent: "")
            return item
        }

        func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.identifier] }
        func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.identifier] }
    }

    private func makeWindow() -> TransparentWindow {
        let window = TransparentWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                                       styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        return window
    }

    func test_awakeFromNib_makesWindowNearlyClearFixedAndScreenSized() {
        let window = makeWindow()

        window.awakeFromNib()

        XCTAssertEqual(window.backgroundColor.alphaComponent, 0.01, accuracy: 0.001)
        XCTAssertFalse(window.isOpaque)
        XCTAssertFalse(window.isMovable)
        if let screen = NSScreen.main {
            XCTAssertEqual(window.frame, screen.frame)
        } else {
            XCTAssertEqual(window.frame.size, NSSize(width: 100, height: 100), "without a screen the frame is left alone")
        }
    }

    func test_awakeFromNib_locksToolbarAndDropsMenuForms() throws {
        let window = makeWindow()
        let items = ToolbarItems()
        let toolbar = NSToolbar(identifier: "test.toolbar")
        toolbar.delegate = items
        toolbar.allowsUserCustomization = true
        window.toolbar = toolbar
        let item = try XCTUnwrap(toolbar.items.first)
        XCTAssertNotNil(item.menuFormRepresentation)

        window.awakeFromNib()

        XCTAssertFalse(toolbar.allowsUserCustomization)
        XCTAssertFalse(toolbar.allowsExtensionItems)
        XCTAssertNil(item.menuFormRepresentation)
    }

    func test_passThrough_letsClicksThroughOnlyWhileOn() {
        let window = makeWindow()
        let isPassThrough = Watchable(false)
        window.isPassThrough = isPassThrough
        window.awakeFromNib()
        XCTAssertFalse(window.ignoresMouseEvents)

        isPassThrough.value = true
        XCTAssertTrue(window.ignoresMouseEvents)

        isPassThrough.value = false
        XCTAssertFalse(window.ignoresMouseEvents)
    }

    func test_passThrough_defaultsToAppWideState() {
        XCTAssertTrue(makeWindow().isPassThrough === NotificationCenter.isPassThrough)
    }

    func test_appMainWindow_isTransparentWindow() {
        let windows = NSApp.windows.compactMap { $0 as? TransparentWindow }
        XCTAssertFalse(windows.isEmpty, "Main.storyboard's window is a TransparentWindow")
        windows.forEach { XCTAssertFalse($0.isMovable) }
    }
}
