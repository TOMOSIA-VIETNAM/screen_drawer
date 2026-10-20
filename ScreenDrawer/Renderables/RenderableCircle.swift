//
//  RenderableCircle.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 12/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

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

        super.mouseMoved(to: point)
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
    }

    override func hiddenResizeView(_ isHidden: Bool) {
        super.hiddenResizeView(isHidden)
        if !isHidden {
            super.mouseMoved(to: CGPoint(x: 1, y: 1))
        }
    }
}
