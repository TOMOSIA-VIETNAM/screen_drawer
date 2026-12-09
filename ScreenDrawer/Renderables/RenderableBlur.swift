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

/// A rectangle that hides what is under it: once drawn, the screen below is captured, pixelated and painted over the area.
/// The picture is a snapshot, so it stays as it was when the rectangle was drawn.
final class RenderableBlur: Renderable {
    var origin: CGPoint

    /// The pixelated screen under the rectangle, set once the capture is back
    var snapshot: CGImage?

    /// The screen could not be captured (no permission, ...): the area is covered with a flat colour so nothing leaks
    var isUnavailable = false

    override var actionName: String {
        Copy("renderable.type.blur")
    }

    required init(origin: CGPoint) {
        self.origin = origin
        super.init(path: NSBezierPath())
        // The look while it is being drawn, before there is a snapshot
        strokeColor = NSColor.white.withAlphaComponent(0.9)
        fillColor = NSColor.black.withAlphaComponent(0.3)
        lineWidth = 1
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    override func render() {
        // Between mouse down and the first drag there is no rectangle yet, and an empty path has no bounds (asking for them raises)
        guard !path.isEmpty else { return }
        let rect = path.bounds

        if let snapshot = snapshot, let context = NSGraphicsContext.current?.cgContext {
            context.saveGState()
            context.interpolationQuality = .none
            context.draw(snapshot, in: rect)
            context.restoreGState()
        } else if isUnavailable {
            NSColor.darkGray.setFill()
            path.fill()
        } else {
            super.render()
        }
    }

    override func mouseMoved(to point: CGPoint) {
        path = NSBezierPath(rect: NSRect.from(start: origin, diagonallyOpposite: point))
        super.mouseMoved(to: point)
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        origin.x += distance.x
        origin.y += distance.y
    }
}
