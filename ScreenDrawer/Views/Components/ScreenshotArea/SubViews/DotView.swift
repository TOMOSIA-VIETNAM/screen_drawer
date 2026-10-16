//
//  DotView.swift
//  ScreenDrawer
//
//  Created by kii on 08/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class DotView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func setup() {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        layer?.backgroundColor = NSColor.gray.cgColor
        layer?.cornerRadius = 6
        layer?.borderWidth = 1
        layer?.borderColor = NSColor.white.cgColor
        frame.size = .init(width: 10, height: 10)
    }
}
