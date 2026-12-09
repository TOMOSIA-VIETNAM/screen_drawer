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

import Cocoa

final class ShapeRadioButton: IconRadioButton<DrawingViewModel.Shape> {
    var modified = false {
        didSet { updateIcon() }
    }

    override func setup() {
        super.setup()
        switch representedItem {
        case .arrow: toolTip = Copy("toolbar.shape.arrow")
        case .line: toolTip = Copy("toolbar.shape.line")
        case .rect: toolTip = Copy("toolbar.shape.rect")
        case .circle: toolTip = Copy("toolbar.shape.circle")
        case .text: toolTip = Copy("toolbar.shape.text")
        case .highlighter: toolTip = Copy("toolbar.shape.highlighter")
        case .blur: toolTip = Copy("toolbar.shape.blur")
        }
    }

    override func updateIcon() {
        if modified {
            switch representedItem {
            case .arrow: imageView.image = Image.Shape.arrowModified
            case .line: imageView.image = Image.Shape.line
            case .rect: imageView.image = Image.Shape.rectangle
            case .circle: imageView.image = Image.Shape.circle
            case .text: imageView.image = Image.Shape.text
            case .highlighter: imageView.image = Image.Shape.highlighter
            case .blur: imageView.image = Image.Shape.blur
            }
        } else {
            switch representedItem {
            case .arrow: imageView.image = Image.Shape.arrowModified
            case .line: imageView.image = Image.Shape.line
            case .rect: imageView.image = Image.Shape.rectangle
            case .circle: imageView.image = Image.Shape.circle
            case .text: imageView.image = Image.Shape.text
            case .highlighter: imageView.image = Image.Shape.highlighter
            case .blur: imageView.image = Image.Shape.blur
            }
        }
    }
}
