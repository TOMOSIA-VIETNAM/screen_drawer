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

enum Image {
    enum Shape {
        static let line = #imageLiteral(resourceName: "iconLine")
        static let arrow = #imageLiteral(resourceName: "iconArrow")
        static let lineModified = #imageLiteral(resourceName: "iconLineModified")
        static let arrowModified = #imageLiteral(resourceName: "iconArrowModified")
        static let rectangle = #imageLiteral(resourceName: "iconRectangle")
        static let circle = #imageLiteral(resourceName: "iconCircle")
        static let text = #imageLiteral(resourceName: "iconText")
        static let highlighter = #imageLiteral(resourceName: "iconHighlighter")
        static let blur = #imageLiteral(resourceName: "iconBlur")
        static let screenshoot = #imageLiteral(resourceName: "iconScreenShot")
        static let pickerColor = #imageLiteral(resourceName: "iconPickerColor")
        static let editBrush = #imageLiteral(resourceName: "iconEditBrush")
        static let setting = #imageLiteral(resourceName: "iconSetting")
        static let save = #imageLiteral(resourceName: "iconSave")
        static let record = #imageLiteral(resourceName: "iconRecord")
        static let stopRecord = #imageLiteral(resourceName: "iconStopRecord")
    }
}
