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

final class SliderBrushViewTests: XCTestCase {

    private func slider(of view: NSView) throws -> NSSlider {
        try XCTUnwrap(fDescendants(of: view, NSSlider.self).first)
    }

    func test_init_sliderRangeAndValueMatchBrushConstants() throws {
        let view = SliderBrushView(frame: .zero)
        let slider = try slider(of: view)
        XCTAssertEqual(slider.minValue, Double(Constants.minWidthBrush))
        XCTAssertEqual(slider.maxValue, Double(Constants.maxWidthBrush))
        XCTAssertEqual(slider.doubleValue, Double(Constants.brushWidth))
        XCTAssertEqual(view.onchangedValue.value, Constants.brushWidth)
        XCTAssertFalse(view.isHidden)
        XCTAssertEqual(view.material, .hudWindow)
        XCTAssertEqual(fDescendants(of: view, DotView.self).count, 2)
    }

    func test_initCoder_buildsTheSameControls() throws {
        let view = try XCTUnwrap(fDecode(SliderBrushView.self, archiving: NSVisualEffectView()))
        XCTAssertEqual(try slider(of: view).maxValue, Double(Constants.maxWidthBrush))
        XCTAssertEqual(view.material, .hudWindow)
    }

    func test_movingSlider_publishesWholeNumberWidth() throws {
        let view = SliderBrushView(frame: .zero)
        let slider = try slider(of: view)
        var received: [CGFloat] = []
        view.onchangedValue.value(self) { received.append($0) }

        slider.doubleValue = 7.4
        XCTAssertTrue(NSApp.sendAction(try XCTUnwrap(slider.action), to: slider.target, from: slider))

        XCTAssertEqual(received, [Constants.brushWidth, 7])
        XCTAssertEqual(view.onchangedValue.value, 7)
    }

    func test_updateColor_tintsDotsAndTrack() throws {
        let view = SliderBrushView(frame: .zero)
        view.updateColor(.systemRed)
        let dots = fDescendants(of: view, DotView.self)
        XCTAssertEqual(dots.count, 2)
        dots.forEach { XCTAssertEqual($0.layer?.backgroundColor, NSColor.systemRed.cgColor) }
        XCTAssertEqual(try slider(of: view).trackFillColor, .systemRed)
    }
}
