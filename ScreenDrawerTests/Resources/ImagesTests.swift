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

final class ImagesTests: XCTestCase {

    func test_shapeImages_loadFromAssetCatalog() {
        let images: [(NSImage, String)] = [
            (Image.Shape.line, "iconLine"), (Image.Shape.arrow, "iconArrow"),
            (Image.Shape.lineModified, "iconLineModified"), (Image.Shape.arrowModified, "iconArrowModified"),
            (Image.Shape.rectangle, "iconRectangle"), (Image.Shape.circle, "iconCircle"),
            (Image.Shape.text, "iconText"), (Image.Shape.highlighter, "iconHighlighter"), (Image.Shape.blur, "iconBlur"), (Image.Shape.screenshoot, "iconScreenShot"),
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
