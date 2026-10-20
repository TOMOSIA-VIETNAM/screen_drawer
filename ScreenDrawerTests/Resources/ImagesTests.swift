//
//  ImagesTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class ImagesTests: XCTestCase {

    func test_shapeImages_loadFromAssetCatalog() {
        let images: [(NSImage, String)] = [
            (Image.Shape.line, "iconLine"), (Image.Shape.arrow, "iconArrow"),
            (Image.Shape.lineModified, "iconLineModified"), (Image.Shape.arrowModified, "iconArrowModified"),
            (Image.Shape.rectangle, "iconRectangle"), (Image.Shape.circle, "iconCircle"),
            (Image.Shape.text, "iconText"), (Image.Shape.screenshoot, "iconScreenShot"),
            (Image.Shape.pickerColor, "iconPickerColor"), (Image.Shape.editBrush, "iconEditBrush"),
            (Image.Shape.setting, "iconSetting"), (Image.Shape.save, "iconSave"),
            (Image.Shape.record, "iconRecord"), (Image.Shape.stopRecord, "iconStopRecord"),
        ]
        for (image, name) in images {
            XCTAssertEqual(image.name(), name)
            XCTAssertGreaterThan(image.size.width, 0, name)
            XCTAssertGreaterThan(image.size.height, 0, name)
        }
    }
}
