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
    private var startPoint: NSPoint?
    private var endPoint: NSPoint?
    var areaFrame: CGRect = .zero
    var rectangle: NSRect = .zero
    var isDrawingRect: Watchable<Bool> = .init(true)
    var backgroundView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var areaView: NSView = create {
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
        NSTrackingArea.setup(in: self)

        wantsLayer = true
        layer?.masksToBounds = true
        areaView.wantsLayer = true
        areaView.layer?.masksToBounds = true
        areaView.layer?.cornerRadius = 5
        areaView.frame = areaFrame

        backgroundView.wantsLayer = true
        backgroundView.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.5).cgColor
        addSubview(backgroundView)
        addSubview(areaView)

        NSLayoutConstraint.activate(
            backgroundView.constraintsFillingSuperview()
        )
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        let image = NSImage(named: "iconLocation")!
        image.size = .init(width: 25, height: 25)
        NSCursor(image: image, hotSpot: .init(x: image.size.width / 2, y: image.size.height / 2)).set()
    }

    override func layout() {
        super.layout()
        updateDashBorder()
    }

    private func updateDashBorder() {
        areaView.layer?.sublayers?.forEach({ layer in
            if layer as? CAShapeLayer != nil {
                layer.removeFromSuperlayer()
            }
        })
        areaView.addDashedBorder(color: .gray,
                                 lineWidth: 1,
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
