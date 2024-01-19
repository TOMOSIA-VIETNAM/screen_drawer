//
//  HighlightWindowViewController.swift
//  ScreenDrawer
//
//  Created by kii on 18/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import AppKit

class HighlightWindowController: NSWindowController, NSWindowDelegate {
    // MARK: - Initializers

    var windownNumber: Int?

    init() {
        let bounds = NSRect(x: 0, y: 0, width: 0, height: 0)
        let window = NSWindow(contentRect: bounds, styleMask: .borderless, backing: .buffered, defer: true)
        window.title = "HighlightWindowController"
        window.isOpaque = false
        window.level = .screenSaver
        window.backgroundColor = NSColor.clear
        window.isOpaque = false
        window.ignoresMouseEvents = true
        window.contentView?.wantsLayer = true
        super.init(window: window)
        window.delegate = self
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
