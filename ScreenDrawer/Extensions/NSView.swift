//
//  NSView.swift
//  ScreenDrawer
//
//  Created by kii on 04/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

extension NSView {
    func addDashedBorder(color: NSColor, lineWidth: CGFloat, offset: CGPoint) {
        let shapeLayer: CAShapeLayer = CAShapeLayer()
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
}
