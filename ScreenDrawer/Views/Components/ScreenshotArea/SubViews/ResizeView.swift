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

class ResizeView: NSView {
    var canChangeCursor: Bool = true

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NSTrackingArea.setup(in: self)
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        if canChangeCursor {
            let position = event.locationInWindow
            cursorCornerPosition(position)
        }
    }

    override func mouseExited(with event: NSEvent) {
        NSCursor.arrow.set()
    }

    /// Sets (never pushes) the cursor: this runs on every mouse move, and pushes without pops pile up on the cursor stack
    func cursorCornerPosition(_ locationInView: CGPoint) {
        let sensitiveArea: CGFloat = 10
        let nearTop = locationInView.y > frame.maxY - sensitiveArea
        let nearBottom = locationInView.y < frame.minY + sensitiveArea
        let nearRight = locationInView.x > frame.maxX - sensitiveArea
        let nearLeft = locationInView.x < frame.minX + sensitiveArea

        if nearTop || nearBottom {
            NSCursor.resizeUpDown.set()
            if nearTop && nearLeft || nearBottom && nearRight {
                let image = NSCursor.resizeUpDown.image.imageRotatedByDegreess(degrees: 45)
                NSCursor(image: image, hotSpot: .init(x: image.size.width / 2, y: image.size.height / 2)).set()
            } else if nearTop && nearRight || nearBottom && nearLeft {
                let image = NSCursor.resizeUpDown.image.imageRotatedByDegreess(degrees: 135)
                NSCursor(image: image, hotSpot: .init(x: image.size.width / 2, y: image.size.height / 2)).set()
            }
        } else if nearRight || nearLeft {
            NSCursor.resizeLeftRight.set()
        } else {
            NSCursor.openHand.set()
        }
    }
}
