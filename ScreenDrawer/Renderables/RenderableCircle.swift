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

final class RenderableCircle: Renderable {
    private var center: CGPoint

    override var actionName: String {
        Copy("renderable.type.circle")
    }

    required init(center: CGPoint) {
        self.center = center
        let newPath = NSBezierPath()
        super.init(path: newPath)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    override func setup() {
        super.setup()
        wantsLayer = true

        [leftBottomDotView, leftTopDotView, rightTopDotView, rightBottomDotView]
            .forEach { self.resizeView.addSubview($0) }
    }

    override func mouseMoved(to point: CGPoint) {
        let radius = Math.Line(from: center, to: point).length
        let circle = Math.Circle(center: center, radius: radius)
        path = NSBezierPath(ovalIn: circle.frame)
        placeStepBadge(center: center, radius: radius)

        super.mouseMoved(to: point)
    }

    /// The circle starts at its centre, so a badge left there would cover what is being circled: it rides the top of the outline instead
    private func placeStepBadge(center: CGPoint, radius: CGFloat) {
        stepBadge?.mouseMoved(to: CGPoint(x: center.x, y: center.y + radius))
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        center.x += distance.x
        center.y += distance.y
    }

    override func resize(rect: CGRect) {
        super.resize(rect: rect)

        let newCenter = NSPoint(x: rect.midX, y: rect.midY)

        let toPoint: NSPoint = rect.width > rect.height ? .init(x: rect.midX, y: rect.maxY) : .init(x: rect.maxX, y: rect.midY)

        let radius = Math.Line(from: newCenter, to: toPoint).length
        let circle = Math.Circle(center: newCenter, radius: radius)
        path = NSBezierPath(ovalIn: circle.frame)
        placeStepBadge(center: newCenter, radius: radius)
    }

    override func hiddenResizeView(_ isHidden: Bool) {
        super.hiddenResizeView(isHidden)
        if !isHidden {
            super.mouseMoved(to: CGPoint(x: 1, y: 1))
        }
    }
}
