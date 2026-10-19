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
        maskImage = Self.roundedMask
    }

    /// The blur is drawn by the window server, so the layer's corner radius does not clip it — the mask image does.
    private static let roundedMask: NSImage = {
        let radius = Constants.toolbarCornerRadius
        let side = radius * 2 + 1
        let mask = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        mask.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        mask.resizingMode = .stretch
        return mask
    }()
}
