//
//  RenderableRect.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 11/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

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
