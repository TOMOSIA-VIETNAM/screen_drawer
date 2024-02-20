//
//  ShapeRadioButton.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 28/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class ActionRadioButton: BaseRadioButton<DrawingViewModel.Action> {
    enum Metrics {
        static let imageInset = NSEdgeInsets.allEdges(8)
    }

    var modified = false {
        didSet { updateIcon() }
    }

    var tintColor: NSColor = .white {
        didSet { reloadStyle() }
    }

    let imageView: NSImageView = create {
        $0.imageAlignment = .alignCenter
        $0.imageScaling = .scaleProportionallyDown
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override func setup() {
        super.setup()
        addSubview(imageView)
        NSLayoutConstraint.activate(
            imageView.constraintsFillingSuperview(insets: Metrics.imageInset)
        )
        updateIcon()
    }

    override func styleNormal() {
        super.styleNormal()
        layer?.borderColor = tintColor.cgColor
        layer?.backgroundColor = NSColor.gray.cgColor
    }

    override func styleSelected() {
        super.styleSelected()
        layer?.borderColor = tintColor.cgColor
        layer?.backgroundColor = tintColor.cgColor
    }

    func updateIcon() {
        if modified {
            switch representedItem {
            case .screenshot: imageView.image = Image.Shape.screenshoot
            case .pickerColor: imageView.image = Image.Shape.pickerColor
            case .editBrush: imageView.image = Image.Shape.editBrush
            case .setting: imageView.image = Image.Shape.setting
            case .save: imageView.image = Image.Shape.save
            case .record: imageView.image = Image.Shape.record
            case .none: imageView.image = nil
            }
        } else {
            switch representedItem {
            case .screenshot: imageView.image = Image.Shape.screenshoot
            case .pickerColor: imageView.image = Image.Shape.pickerColor
            case .editBrush: imageView.image = Image.Shape.editBrush
            case .setting: imageView.image = Image.Shape.setting
            case .save: imageView.image = Image.Shape.save
            case .record: imageView.image = Image.Shape.record
            case .none: imageView.image = nil
            }
        }
    }
}
