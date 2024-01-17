//
//  AreaDrawingView.swift
//  ScreenDrawer
//
//  Created by kii on 17/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class AreaDrawingView: NSView {
    private let borderWidth: CGFloat = 10

    var areaFrame: CGRect = .zero
    var startPoint: NSPoint?
    var endPoint: NSPoint?
    var rectangle: NSRect = .zero
    var isDrawingRect: Watchable<Bool> = .init(true)

    var areaView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var backgroundView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        die()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if let startPoint = startPoint, let endPoint = endPoint {
            let rect = NSRect(x: min(startPoint.x, endPoint.x),
                              y: min(startPoint.y, endPoint.y),
                              width: abs(startPoint.x - endPoint.x),
                              height: abs(startPoint.y - endPoint.y))
            areaView.frame = rect
            areaFrame = rect
            backgroundView.addHoleView(frame: rect)
        }
    }

    func reset() {
        areaFrame = .zero
        startPoint = nil
        endPoint = nil
        rectangle = .zero
        areaView.frame = .zero
        backgroundView.layer?.mask = nil
    }

    private func setup() {
        wantsLayer = true
        layer?.masksToBounds = true

        areaView.wantsLayer = true
        areaView.layer?.masksToBounds = true
        areaView.layer?.cornerRadius = 5
        areaView.frame = areaFrame

        backgroundView.wantsLayer = true
        backgroundView.layer?.backgroundColor = NSColor.darkGray.withAlphaComponent(0.1).cgColor
        addSubview(backgroundView)
        addSubview(areaView)

        NSLayoutConstraint.activate(
            backgroundView.constraintsFillingSuperview()
        )
    }

    override func layout() {
        super.layout()
        updateDashBorder()
    }

    func updateDashBorder() {
        areaView.layer?.sublayers?.forEach({ layer in
            if layer as? CAShapeLayer != nil {
                layer.removeFromSuperlayer()
            }
        })
        areaView.addDashedBorder(color: .gray,
                                 lineWidth: 3,
                                 offset: .init(x: borderWidth, y: borderWidth))
    }

    override func mouseDown(with event: NSEvent) {
        isDrawingRect.value = true
        if rectangle != .zero { return }
        startPoint = convert(event.locationInWindow, from: nil)
        endPoint = startPoint
        setNeedsDisplay(bounds)
    }

    override func mouseDragged(with event: NSEvent) {
        if rectangle != .zero { return }
        endPoint = convert(event.locationInWindow, from: nil)
        setNeedsDisplay(bounds)
    }

    override func mouseUp(with event: NSEvent) {
        isDrawingRect.value = false
        if rectangle != .zero { return }
        if let startPoint = startPoint, let endPoint = endPoint {
            let rect = NSRect(x: min(startPoint.x, endPoint.x),
                              y: min(startPoint.y, endPoint.y),
                              width: abs(startPoint.x - endPoint.x),
                              height: abs(startPoint.y - endPoint.y))
            rectangle = rect
        }

        startPoint = nil
        endPoint = nil
        setNeedsDisplay(bounds)
    }
}
