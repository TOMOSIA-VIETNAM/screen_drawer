//
//  ColorTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class ColorTests: XCTestCase {

    private func components(_ color: NSColor) -> [CGFloat] {
        let rgb = color.usingColorSpace(.deviceRGB)!
        return [rgb.redComponent, rgb.greenComponent, rgb.blueComponent, rgb.alphaComponent]
    }

    func test_recommendBarBackground_is45474BOpaque() {
        let expected: [CGFloat] = [0x45 / 255.0, 0x47 / 255.0, 0x4B / 255.0, 1]
        zip(components(Color.recommendBarBackground), expected).forEach { XCTAssertEqual($0, $1, accuracy: 0.001) }
    }

    func test_textBarBackground_isB6BBC4At70Percent() {
        let expected: [CGFloat] = [0xB6 / 255.0, 0xBB / 255.0, 0xC4 / 255.0, 0.7]
        zip(components(Color.textBarBackground), expected).forEach { XCTAssertEqual($0, $1, accuracy: 0.001) }
    }
}
