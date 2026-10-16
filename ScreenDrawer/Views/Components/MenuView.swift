//
//  MenuView.swift
//  ScreenDrawer
//
//  Created by Mac on 28/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa

class MenuView: NSVisualEffectView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        applyToolbarStyle()
        isHidden = false
    }
}

extension NSVisualEffectView {
    /// Frosted dark glass shared by the floating toolbars: the screen shows through, the icons stay readable
    func applyToolbarStyle() {
        material = .hudWindow
        blendingMode = .behindWindow
        state = .active
        appearance = NSAppearance(named: .vibrantDark)
        wantsLayer = true
        layer?.cornerRadius = Constants.toolbarCornerRadius
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
        setToolbarCorners(.all)
    }

    /// Rounds only the given corners. The blur is drawn by the window server, so the layer's
    /// corner radius does not clip it — the mask image does.
    func setToolbarCorners(_ corners: CACornerMask) {
        let radius = Constants.toolbarCornerRadius
        let side = radius * 2 + 1
        let mask = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            let squareCorners: [(CACornerMask, NSPoint)] = [
                (.layerMinXMinYCorner, NSPoint(x: 0, y: 0)),
                (.layerMaxXMinYCorner, NSPoint(x: radius, y: 0)),
                (.layerMinXMaxYCorner, NSPoint(x: 0, y: radius)),
                (.layerMaxXMaxYCorner, NSPoint(x: radius, y: radius)),
            ]
            squareCorners.filter { !corners.contains($0.0) }.forEach {
                NSRect(origin: $0.1, size: NSSize(width: radius + 1, height: radius + 1)).fill()
            }
            return true
        }
        mask.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        mask.resizingMode = .stretch
        maskImage = mask
        layer?.maskedCorners = corners
    }
}

extension CACornerMask {
    static let all: CACornerMask = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
}
