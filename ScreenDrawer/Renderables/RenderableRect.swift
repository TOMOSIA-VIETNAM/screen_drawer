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
import Foundation

final class RenderableRect: Renderable {
    var isHighlight: Bool = true
    var origin: CGPoint

    override var actionName: String {
        Copy("renderable.type.rectangle")
    }

    required init(origin: CGPoint) {
        self.origin = origin
        super.init(path: NSBezierPath())
        lineWidth = 1
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    override func setup() {
        super.setup()

        [leftBottomDotView, leftCenterDotView, leftTopDotView,
         topCenterDotView, bottomCenterDotView, rightTopDotView,
         rightCenterDotView, rightBottomDotView]
            .forEach { self.resizeView.addSubview($0) }
    }

    override func mouseMoved(to point: CGPoint) {
        path = NSBezierPath(roundedRect: NSRect.from(start: origin, diagonallyOpposite: point),
                            xRadius: 2,
                            yRadius: 2)
        super.mouseMoved(to: point)
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        origin.x += distance.x
        origin.y += distance.y
    }

    override func resize(rect: CGRect) {
        super.resize(rect: rect)
        path = NSBezierPath(rect: rect)
    }
}
