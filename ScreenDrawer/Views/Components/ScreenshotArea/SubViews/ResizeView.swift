//
//  ResizeView.swift
//  ScreenDrawer
//
//  Created by kii on 08/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class ResizeView: NSView {
    var canChangeCursor: Bool = true

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
    }

    required init?(coder: NSCoder) {
        die()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NSTrackingArea.setup(in: self)
    }

    override func resetCursorRects() {
        super.resetCursorRects()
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

    func cursorCornerPosition(_ locationInView: CGPoint) {
        let sensitiveArea: CGFloat = 10
        let nearTop = locationInView.y > frame.maxY - sensitiveArea
        let nearBottom = locationInView.y < frame.minY + sensitiveArea
        let nearRight = locationInView.x > frame.maxX - sensitiveArea
        let nearLeft = locationInView.x < frame.minX + sensitiveArea

        if nearTop || nearBottom {
            NSCursor.resizeUpDown.push()
            if nearTop && nearLeft || nearBottom && nearRight {
                let image = NSCursor.resizeUpDown.image.imageRotatedByDegreess(degrees: 45)
                NSCursor(image: image, hotSpot: .init(x: image.size.width / 2, y: image.size.height / 2)).push()
            } else if nearTop && nearRight || nearBottom && nearLeft {
                let image = NSCursor.resizeUpDown.image.imageRotatedByDegreess(degrees: 135)
                NSCursor(image: image, hotSpot: .init(x: image.size.width / 2, y: image.size.height / 2)).push()
            }
        } else if nearRight || nearLeft {
            NSCursor.resizeLeftRight.push()
        } else {
            NSCursor.openHand.push()
        }
    }
}
