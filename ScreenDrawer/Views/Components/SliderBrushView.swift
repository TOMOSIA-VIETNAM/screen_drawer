// Screen Draw
// Copyright (C) 2023 TOMOSIA
// Based on QuickDraw, Copyright (C) Max Chuquimia
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import Cocoa

class SliderBrushView: NSVisualEffectView, Watcher {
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
        applyToolbarStyle()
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
