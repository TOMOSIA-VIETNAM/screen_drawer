//
//  ShapeRadioButton.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 28/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class ActionRadioButton: IconRadioButton<DrawingViewModel.Action> {
    /// Turns the record button into a pulsing red stop button
    var isRecording = false {
        didSet {
            updateIcon()
            reloadStyle()
            updatePulse()
        }
    }

    override var normalFill: NSColor { isRecording ? .systemRed : super.normalFill }
    override var hoverFill: NSColor { isRecording ? NSColor.systemRed.withAlphaComponent(0.75) : super.hoverFill }

    override func setup() {
        super.setup()
        switch representedItem {
        case .screenshot: toolTip = Copy("toolbar.action.screenshot")
        case .editBrush: toolTip = Copy("toolbar.action.editBrush")
        case .pickerColor: toolTip = Copy("toolbar.action.pickerColor")
        case .setting: toolTip = Copy("toolbar.action.setting")
        case .save: toolTip = Copy("toolbar.action.save")
        case .record: toolTip = Copy("toolbar.action.record")
        case .none: toolTip = nil
        }
    }

    override func updateIcon() {
        switch representedItem {
        case .screenshot: imageView.image = Image.Shape.screenshoot
        case .pickerColor: imageView.image = Image.Shape.pickerColor
        case .editBrush: imageView.image = Image.Shape.editBrush
        case .setting: imageView.image = Image.Shape.setting
        case .save: imageView.image = Image.Shape.save
        case .record: imageView.image = isRecording ? Image.Shape.stopRecord : Image.Shape.record
        case .none: imageView.image = nil
        }
    }

    func updatePulse(reduceMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) {
        let key = "recordingPulse"
        guard isRecording, !reduceMotion else {
            layer?.removeAnimation(forKey: key)
            return
        }
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 1.0
        pulse.toValue = 0.55
        pulse.duration = 0.8
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer?.add(pulse, forKey: key)
    }
}
