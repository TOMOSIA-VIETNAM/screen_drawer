//
//  BaseRadioButton.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 28/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

class BaseRadioButton<Item>: RadioButton<Item> {
    var side: CGFloat = 35
    var borderWidth: CGFloat = 3

    override func setup() {
        wantsLayer = true
        layer?.borderWidth = borderWidth

        NSLayoutConstraint.activate(
            widthAnchor.constraint(equalToConstant: side),
            heightAnchor.constraint(equalToConstant: side)
        )
    }

    override func layout() {
        super.layout()
        layer?.cornerRadius = frame.height / 2.0
    }

    override func styleNormal() {
        needsDisplay = true
        alphaValue = 1.0
    }

    override func styleHover() {
        needsDisplay = true
        alphaValue = 0.5
    }

    override func styleSelected() {
        needsDisplay = true
        alphaValue = 1.0
    }
}
