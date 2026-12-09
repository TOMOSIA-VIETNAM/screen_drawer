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

struct Constants {
    static let minWidthBrush: CGFloat = 1
    static let maxWidthBrush: CGFloat = 10
    static let brushWidth: CGFloat = 3
    static let toolbarCornerRadius: CGFloat = 12
    static let defaultFontSize = 20
    static let defaultFilenamePrefix = "ScreenDraw"
    /// Text sizes offered by the toolbar's size list and the Preferences panel
    static let textSizes = [20, 25, 30, 35, 40, 45, 50, 65, 70, 85, 90, 100]
    /// The toolbar's color palette, selectable with keys 1 to 5
    static let colors: [(color: NSColor, name: String)] = [
        (.systemRed, "color.red"),
        (.systemYellow, "color.yellow"),
        (.systemGreen, "color.green"),
        (.systemBlue, "color.blue"),
        (.systemPurple, "color.purple"),
    ]
    /// How long a drawing stays before it starts fading out (Preferences > Fade Out Ink)
    static let fadeOutSeconds = [1, 2, 3, 5, 10, 15, 30]
    static let defaultFadeOutSeconds = 5
    static let defaultFontFamily = FontFamily.sfProDisplay
}
