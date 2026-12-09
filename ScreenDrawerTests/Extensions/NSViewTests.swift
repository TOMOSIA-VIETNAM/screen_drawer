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

final class NSViewTests: XCTestCase {

    private func layerBackedView() -> NSView {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 100, height: 60))
        view.wantsLayer = true
        return view
    }

    private func dashedLayers(in view: NSView) -> [CAShapeLayer] {
        (view.layer?.sublayers ?? []).filter { $0.name == "DashedBorder" }.compactMap { $0 as? CAShapeLayer }
    }

    func test_addDashedBorder_addsConfiguredShapeLayerAtTheBack() throws {
        let view = layerBackedView()
        view.layer?.addSublayer(CALayer())
        view.addDashedBorder(color: .red, lineWidth: 2, offset: CGPoint(x: 4, y: 6))

        let border = try XCTUnwrap(dashedLayers(in: view).first)
        XCTAssertTrue(view.layer?.sublayers?.first === border)
        assertEqual(border.bounds, CGRect(x: 4, y: 6, width: 96, height: 54))
        assertEqual(border.position, CGPoint(x: 50, y: 30))
        XCTAssertEqual(border.lineWidth, 2)
        XCTAssertEqual(border.lineDashPattern, [10, 3])
        XCTAssertEqual(border.lineJoin, .round)
        XCTAssertEqual(border.strokeColor, NSColor.red.cgColor)
        XCTAssertEqual(border.fillColor, NSColor.clear.cgColor)
        assertEqual(try XCTUnwrap(border.path).boundingBox, CGRect(x: 4, y: 6, width: 96, height: 54))
    }

    func test_removeDashedBorder_removesOnlyDashedLayers() {
        let view = layerBackedView()
        let other = CALayer()
        view.layer?.addSublayer(other)
        view.addDashedBorder(color: .red, lineWidth: 1, offset: .zero)
        view.addDashedBorder(color: .blue, lineWidth: 1, offset: .zero)
        XCTAssertEqual(dashedLayers(in: view).count, 2)

        view.removeDashedBorder()

        XCTAssertEqual(dashedLayers(in: view).count, 0)
        XCTAssertTrue(view.layer?.sublayers?.contains(other) == true)
    }

    func test_dashedBorder_withoutLayer_doesNothing() {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
        view.addDashedBorder(color: .red, lineWidth: 1, offset: .zero)
        view.removeDashedBorder()
        view.addHoleView(frame: .zero)
        XCTAssertNil(view.layer)
    }

    func test_addHoleView_masksEverythingButTheHole() throws {
        let view = layerBackedView()
        let hole = CGRect(x: 10, y: 10, width: 20, height: 20)
        view.addHoleView(frame: hole)

        let mask = try XCTUnwrap(view.layer?.mask as? CAShapeLayer)
        let path = try XCTUnwrap(mask.path)
        assertEqual(mask.frame, view.bounds)
        XCTAssertEqual(mask.fillRule, .evenOdd)
        XCTAssertEqual(mask.cornerRadius, 5)
        XCTAssertTrue(path.contains(CGPoint(x: 5, y: 5), using: .evenOdd))
        XCTAssertFalse(path.contains(CGPoint(x: 20, y: 20), using: .evenOdd))
    }
}
