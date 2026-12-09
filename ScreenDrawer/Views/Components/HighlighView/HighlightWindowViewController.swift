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

class HighlightWindowController: NSWindowController, NSWindowDelegate {
    // MARK: - Initializers

    var windownNumber: Int?

    convenience init() {
        let bounds = NSRect(x: 0, y: 0, width: 0, height: 0)
        let window = NSWindow(contentRect: bounds, styleMask: .borderless, backing: .buffered, defer: true)
        window.title = "HighlightWindowController"
        window.isOpaque = false
        window.level = .screenSaver
        window.backgroundColor = NSColor.clear
        window.isOpaque = false
        window.ignoresMouseEvents = true
        window.contentView?.wantsLayer = true
        self.init(window: window)
        window.delegate = self
    }

    // MARK: - Public API

    func highlight(frame: CGRect, animate: Bool) {
        if animate {
            NSAnimationContext.current.duration = 0.1
        }
        let target = animate ? window?.animator() : window
        target?.setFrame(frame, display: false)
        window?.contentView?.layer?.sublayers?.forEach({ layer in
            if layer as? CAShapeLayer != nil {
                layer.removeFromSuperlayer()
            }
        })
        window?.contentView?.addDashedBorder(color: .white,
                                            lineWidth: 1,
                                            offset: .init(x: 5, y: 5))
    }
}
