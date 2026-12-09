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

final class HighlightWindowViewControllerTests: XCTestCase {

    private func dashedBorders(_ controller: HighlightWindowController) -> [CAShapeLayer] {
        (controller.window?.contentView?.layer?.sublayers ?? []).compactMap { $0 as? CAShapeLayer }
    }

    func test_init_createsClickThroughTransparentWindowAboveEverything() throws {
        let controller = HighlightWindowController()
        let window = try XCTUnwrap(controller.window)
        XCTAssertEqual(window.styleMask, .borderless)
        XCTAssertEqual(window.level, .screenSaver)
        XCTAssertEqual(window.backgroundColor, .clear)
        XCTAssertFalse(window.isOpaque)
        XCTAssertTrue(window.ignoresMouseEvents)
        XCTAssertTrue(window.delegate === controller)
        XCTAssertEqual(window.title, "HighlightWindowController")
        XCTAssertNil(controller.windownNumber)
    }

    func test_highlight_withoutAnimation_movesWindowAndDrawsOneDashedBorder() {
        let controller = HighlightWindowController()
        let frame = NSRect(x: 40, y: 50, width: 300, height: 200)

        controller.highlight(frame: frame, animate: false)

        XCTAssertEqual(controller.window?.frame, frame)
        let borders = dashedBorders(controller)
        XCTAssertEqual(borders.count, 1)
        XCTAssertEqual(borders.first?.strokeColor, NSColor.white.cgColor)
    }

    func test_highlight_again_replacesBorderButKeepsOtherLayers() {
        let controller = HighlightWindowController()
        let other = CALayer()
        controller.window?.contentView?.layer?.addSublayer(other)

        controller.highlight(frame: NSRect(x: 0, y: 0, width: 100, height: 100), animate: false)
        controller.highlight(frame: NSRect(x: 10, y: 10, width: 200, height: 150), animate: false)

        XCTAssertEqual(dashedBorders(controller).count, 1)
        XCTAssertEqual(dashedBorders(controller).first?.bounds.size, CGSize(width: 195, height: 145))
        XCTAssertTrue(controller.window?.contentView?.layer?.sublayers?.contains(other) ?? false)
    }

    func test_highlight_animated_reachesTargetFrame() {
        let controller = HighlightWindowController()
        let frame = NSRect(x: 20, y: 30, width: 120, height: 80)

        controller.highlight(frame: frame, animate: true)

        let reached = expectation(for: NSPredicate { _, _ in controller.window?.frame == frame }, evaluatedWith: nil)
        wait(for: [reached], timeout: 2)
        XCTAssertEqual(dashedBorders(controller).count, 1)
    }
}
