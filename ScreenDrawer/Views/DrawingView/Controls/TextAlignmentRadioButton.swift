//
//  ShapeRadioButton.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 28/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class TextAlignmentRadioButton: BaseRadioButton<TextAlignment> {
    enum Metrics {
        static let imageInset = NSEdgeInsets.allEdges(5)
    }

    private let imageView: NSImageView = create {
        $0.imageAlignment = .alignCenter
        $0.imageScaling = .scaleProportionallyDown
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override func layout() {
        super.layout()
        layer?.cornerRadius = 3
    }

    override func setup() {
        super.setup()
        addSubview(imageView)
        NSLayoutConstraint.activate(
            imageView.constraintsFillingSuperview(insets: Metrics.imageInset)
        )
        updateNormalIcon()
    }

    override func styleNormal() {
        super.styleNormal()
        updateNormalIcon()
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    override func styleHover() {
        super.styleHover()
        updateNormalIcon()
        layer?.backgroundColor = Color.recommendBarBackground.withAlphaComponent(0.4).cgColor
    }

    override func styleSelected() {
        super.styleSelected()
        updateSelectedIcon()
        layer?.backgroundColor = Color.recommendBarBackground.cgColor
    }

    func updateNormalIcon() {
        switch representedItem {
        case .left: imageView.image = NSImage(named: "iconTextLeft")
        case .center: imageView.image = NSImage(named: "iconTextCenter")
        case .right: imageView.image = NSImage(named: "iconTextRight")
        }
    }

    func updateSelectedIcon() {
        switch representedItem {
        case .left: imageView.image = NSImage(named: "iconTextLeftSelected")
        case .center: imageView.image = NSImage(named: "iconTextCenterSelected")
        case .right: imageView.image = NSImage(named: "iconTextRightSelected")
        }
    }
}
