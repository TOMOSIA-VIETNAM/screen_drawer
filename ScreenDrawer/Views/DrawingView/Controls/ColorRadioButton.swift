//
//  ColorRadioButton.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class ColorRadioButton: BaseRadioButton<NSColor> {
    let tickImageView: NSImageView = create {
        $0.image = NSImage(named: "iconTick")
        $0.wantsLayer = true
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override func setup() {
        side = 20
        super.setup()
        layer?.backgroundColor = representedItem.cgColor
        addSubview(tickImageView)
        NSLayoutConstraint.activate(
            tickImageView.widthAnchor.constraint(equalToConstant: 15),
            tickImageView.heightAnchor.constraint(equalToConstant: 15),
            tickImageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            tickImageView.centerYAnchor.constraint(equalTo: centerYAnchor)
        )
    }

    override func styleNormal() {
        super.styleNormal()
        layer?.borderWidth = 0
        tickImageView.isHidden = true
    }

    override func styleHover() {
        super.styleHover()
        layer?.borderWidth = 2
        layer?.borderColor = NSColor.white.withAlphaComponent(0.8).cgColor
        tickImageView.isHidden = true
    }

    override func styleSelected() {
        super.styleSelected()
        layer?.borderWidth = 0
        tickImageView.isHidden = false
    }
}
