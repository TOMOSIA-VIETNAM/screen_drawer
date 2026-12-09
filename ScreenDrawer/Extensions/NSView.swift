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

extension NSView {
    func addDashedBorder(color: NSColor, lineWidth: CGFloat, offset: CGPoint) {
        let shapeLayer: CAShapeLayer = CAShapeLayer()
        shapeLayer.name = "DashedBorder"
        let frameSize = frame.size
        let shapeRect = CGRect(x: offset.x, y: offset.y, width: frameSize.width - offset.x, height: frameSize.height - offset.y)

        shapeLayer.bounds = shapeRect
        shapeLayer.position = CGPoint(x: frameSize.width / 2, y: frameSize.height / 2)
        shapeLayer.fillColor = NSColor.clear.cgColor
        shapeLayer.strokeColor = color.cgColor
        shapeLayer.lineWidth = lineWidth
        shapeLayer.lineJoin = CAShapeLayerLineJoin.round
        shapeLayer.lineDashPattern = [10, 3]
        shapeLayer.path = NSBezierPath(roundedRect: shapeRect, xRadius: 5, yRadius: 5).cgPath
        layer?.insertSublayer(shapeLayer, below: nil)
    }

    func removeDashedBorder() {
        layer?.sublayers?.filter { $0.name == "DashedBorder" }.forEach { $0.removeFromSuperlayer() }
    }

    func addHoleView(frame: CGRect) {
        // Create the initial layer from the view bounds.
        let maskLayer = CAShapeLayer()
        maskLayer.frame = bounds
        maskLayer.fillColor = NSColor.black.cgColor

        let path = NSBezierPath(rect: bounds)
        maskLayer.fillRule = CAShapeLayerFillRule.evenOdd

        path.append(NSBezierPath(rect: frame))
        maskLayer.path = path.cgPath
        maskLayer.cornerRadius = 5
        layer?.mask = maskLayer
    }
}
