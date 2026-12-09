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

/// A numbered badge (①②③) for marking the steps of a walkthrough or the places in a bug report.
/// A click drops it; dragging before release moves it.
final class RenderableStep: Renderable {
    enum Metrics {
        static let radius = 15.f
        static let singleDigitFontSize = 16.f
        static let multiDigitFontSize = 13.f
    }

    let number: Int
    private(set) var center: CGPoint

    override var actionName: String {
        Copy("renderable.type.step")
    }

    required init(center: CGPoint, number: Int) {
        self.center = center
        self.number = number
        super.init(path: RenderableStep.badgePath(center: center))
        lineWidth = 0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    private static func badgePath(center: CGPoint) -> NSBezierPath {
        NSBezierPath(ovalIn: CGRect(x: center.x - Metrics.radius,
                                    y: center.y - Metrics.radius,
                                    width: Metrics.radius * 2,
                                    height: Metrics.radius * 2))
    }

    /// Black on light badges (yellow), white on the rest
    var numberColor: NSColor {
        guard let color = (fillColor ?? strokeColor)?.usingColorSpace(.deviceRGB) else { return .white }
        let luminance = 0.299 * color.redComponent + 0.587 * color.greenComponent + 0.114 * color.blueComponent
        return luminance > 0.6 ? .black : .white
    }

    override func render() {
        super.render()

        let fontSize = number >= 10 ? Metrics.multiDigitFontSize : Metrics.singleDigitFontSize
        let text = "\(number)" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: fontSize),
            .foregroundColor: numberColor,
        ]
        let size = text.size(withAttributes: attributes)
        text.draw(at: CGPoint(x: center.x - size.width / 2, y: center.y - size.height / 2), withAttributes: attributes)
    }

    override func mouseMoved(to point: CGPoint) {
        center = point
        path = RenderableStep.badgePath(center: point)
        super.mouseMoved(to: point)
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        center.x += distance.x
        center.y += distance.y
    }
}
