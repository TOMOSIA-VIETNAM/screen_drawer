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
    var borderWidth: CGFloat = 0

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
    }

    override func styleHover() {
        needsDisplay = true
    }

    override func styleSelected() {
        needsDisplay = true
    }
}

/// Round toolbar button showing an icon: a faint fill at rest, brighter on hover, filled with `tintColor` when selected
class IconRadioButton<Item>: BaseRadioButton<Item> {
    var tintColor: NSColor = .white {
        didSet { reloadStyle() }
    }

    var normalFill: NSColor { NSColor.white.withAlphaComponent(0.1) }
    var hoverFill: NSColor { NSColor.white.withAlphaComponent(0.25) }

    let imageView: NSImageView = create {
        $0.imageAlignment = .alignCenter
        $0.imageScaling = .scaleProportionallyDown
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override func setup() {
        super.setup()
        addSubview(imageView)
        NSLayoutConstraint.activate(
            imageView.constraintsFillingSuperview(insets: .allEdges(8))
        )
        updateIcon()
    }

    func updateIcon() {}

    override func styleNormal() {
        super.styleNormal()
        layer?.backgroundColor = normalFill.cgColor
    }

    override func styleHover() {
        super.styleHover()
        layer?.backgroundColor = hoverFill.cgColor
    }

    override func styleSelected() {
        super.styleSelected()
        layer?.backgroundColor = tintColor.cgColor
    }
}
