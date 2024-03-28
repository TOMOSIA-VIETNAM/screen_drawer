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

extension NSView {
    func bringSubviewToFront(_ view: NSView) {
        var theView = view
        sortSubviews({ viewA, viewB, rawPointer in
            let view = rawPointer?.load(as: NSView.self)
            switch view {
            case viewA:
                return ComparisonResult.orderedDescending
            case viewB:
                return ComparisonResult.orderedAscending
            default:
                return ComparisonResult.orderedSame
            }
        }, context: &theView)
    }

    func bringSubviewToBehind(_ view: NSView) {
        var theView = view
        sortSubviews({ viewA, viewB, rawPointer in
            let view = rawPointer?.load(as: NSView.self)
            switch view {
            case viewA:
                return ComparisonResult.orderedAscending
            case viewB:
                return ComparisonResult.orderedDescending
            default:
                return ComparisonResult.orderedSame
            }
        }, context: &theView)
    }
}
