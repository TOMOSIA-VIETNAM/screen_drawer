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

import AppKit

extension NSRect {
    var flippedScreenBounds: NSRect {
        flipped(screenFrame: NSScreen.screens.first?.frame)
    }

    var flippedWitoutMenuScreenBounds: NSRect {
        flipped(screenFrame: NSScreen.screens.first?.frame, menuBarHeight: NSApplication.shared.mainMenu?.menuBarHeight)
    }

    /// Converts between bottom-left (AppKit) and top-left (Quartz) origins relative to the primary screen
    /// (height 0 when there is none), moving the result down by `menuBarHeight`
    func flipped(screenFrame: NSRect?, menuBarHeight: CGFloat? = nil) -> NSRect {
        let screenHeight = screenFrame?.maxY ?? 0
        var flippedBounds = self
        flippedBounds.origin.y = screenHeight - maxY + (menuBarHeight ?? 0)
        return flippedBounds
    }
}
