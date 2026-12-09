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
