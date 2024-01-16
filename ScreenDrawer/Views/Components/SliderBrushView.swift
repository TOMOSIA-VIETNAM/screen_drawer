//
//  SliderBrushView.swift
//  ScreenDrawer
//
//  Created by kii on 09/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class SliderBrushView: NSView, Watcher {
    let onchangedValue: Watchable<CGFloat> = .init(Constants.brushWidth)

    private var stackView: NSStackView = create {
        $0.spacing = 10
        $0.orientation = .horizontal
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var slider: NSSlider = NSSlider(value: Constants.brushWidth,
                                            minValue: Constants.minWidthBrush,
                                            maxValue: Constants.maxWidthBrush,
                                            target: nil, action: nil)

    private let smallDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private let largeDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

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
        layer?.borderWidth = 2
        isHidden = false
        slider.target = self
        slider.action = #selector(sliderValueChanged)
        smallDotView.layer?.cornerRadius = 7.5
        largeDotView.frame.size = .init(width: 30, height: 30)
        largeDotView.layer?.cornerRadius = 15

        addSubview(stackView)
        stackView.addArrangedSubview(smallDotView)
        stackView.addArrangedSubview(slider)
        stackView.addArrangedSubview(largeDotView)

        NSLayoutConstraint.activate(
            stackView.constraintsFillingSuperview(insets: .allEdges(10))
        )

        NSLayoutConstraint.activate(
            smallDotView.heightAnchor.constraint(equalToConstant: 15),
            smallDotView.widthAnchor.constraint(equalToConstant: 15),
            largeDotView.widthAnchor.constraint(equalToConstant: 30)
        )
    }

    func updateColor(_ selectedColor: NSColor) {
        smallDotView.layer?.backgroundColor = selectedColor.cgColor
        largeDotView.layer?.backgroundColor = selectedColor.cgColor
        slider.trackFillColor = selectedColor
    }

    @objc
    func sliderValueChanged(_ sender: NSSlider) {
        onchangedValue.value = CGFloat(sender.integerValue)
    }
}
