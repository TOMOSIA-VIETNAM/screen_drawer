//
//  ColorView.swift
//  ScreenDrawer
//
//  Created by Mac on 28/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa

class ColorView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.cornerRadius = 5
        layer?.masksToBounds = true
        layer?.backgroundColor = Color.recommendBarBackground.cgColor
        layer?.borderColor = Color.borderLine.cgColor
//        layer?.borderWidth = 2
        isHidden = false
    }
}
