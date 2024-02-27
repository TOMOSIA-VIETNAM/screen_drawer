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
        setup()
    }

    required init?(coder: NSCoder) {
        die()
    }

    override func mouseMoved(to point: CGPoint) {
        super.mouseMoved(to: point)
        path = NSBezierPath(roundedRect: NSRect.from(start: origin, diagonallyOpposite: point),
                            xRadius: 2,
                            yRadius: 2)
        let pathBounds = path.bounds
        let frame = CGRect(x: pathBounds.origin.x - parentPadding,
                           y: pathBounds.origin.y - parentPadding,
                           width: pathBounds.size.width + (2 * parentPadding),
                           height: pathBounds.size.height + (2 * parentPadding))
        setFrameOrigin(frame.origin)
        setFrameSize(frame.size)
        layoutFrame()
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        origin.x += distance.x
        origin.y += distance.y
        let pathBounds = path.bounds
        let frame = CGRect(x: pathBounds.origin.x - parentPadding,
                           y: pathBounds.origin.y - parentPadding,
                           width: pathBounds.size.width + (2 * parentPadding),
                           height: pathBounds.size.height + (2 * parentPadding))
        setFrameOrigin(frame.origin)
    }

    var resizeFrame: CGRect = .zero
    private var resizeType: ResizeType = .none
    private var parentPadding: CGFloat = 30
    private var childPadding: CGFloat = 10
    private var dotWidth: CGFloat = 10
    private var originalFrame: CGRect = .zero
    private var newFrame: CGRect?
    let resizePanGesture: NSPanGestureRecognizer = create {
        $0.action = #selector(resizePanGesture(_:))
    }

    var resizeView: ResizeView = create {
        $0.wantsLayer = true
        $0.translatesAutoresizingMaskIntoConstraints = false
        $0.layer?.masksToBounds = false
        $0.canChangeCursor = false
    }

    private var leftBottomDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var leftCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var leftTopDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var rightBottomDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var rightCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var rightTopDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var bottomCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var topCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    func hiddenResizeView(_ isHidden: Bool) {
        resizeView.isHidden = isHidden
        resizePanGesture.isEnabled = !isHidden
    }

    override func layout() {
        super.layout()
        let frame = resizeView.frame
        updateNewFrame(frame)
        updateDashBorder()
        updateDotView(frame)
	    }

    func setup() {
        hiddenResizeView(true)
        wantsLayer = true
        resizePanGesture.target = self
        resizeView.addGestureRecognizer(resizePanGesture)
        resizeView.frame = resizeFrame
        addSubview(resizeView)
        [leftBottomDotView, leftCenterDotView, leftTopDotView,
         topCenterDotView, bottomCenterDotView, rightTopDotView,
         rightCenterDotView, rightBottomDotView]
            .forEach { self.resizeView.addSubview($0) }
    }

    func layoutFrame() {
        let frame = CGRect(x: childPadding,
                           y: childPadding,
                           width: frame.width - (2 * childPadding),
                           height: frame.height - (2 * childPadding))
        print("Layout Frame \(frame)")
        updateNewFrame(frame)
    }

    private func updateDashBorder() {
        resizeView.removeDashedBorder()
        resizeView.addDashedBorder(color: .gray,
                                   lineWidth: 1,
                                   offset: .init(x: dotWidth, y: dotWidth))
    }

    private func updateDotView(_ frame: CGRect) {
        leftBottomDotView.frame.origin = .init(x: 0, y: 0)
        leftCenterDotView.frame.origin = .init(x: 0, y: frame.height / 2)
        leftTopDotView.frame.origin = .init(x: 0, y: frame.height - dotWidth)
        bottomCenterDotView.frame.origin = .init(x: frame.width / 2, y: 0)
        topCenterDotView.frame.origin = .init(x: frame.width / 2, y: frame.height - dotWidth)
        rightTopDotView.frame.origin = .init(x: frame.width - dotWidth, y: frame.height - dotWidth)
        rightCenterDotView.frame.origin = .init(x: frame.width - dotWidth, y: frame.height / 2)
        rightBottomDotView.frame.origin = .init(x: frame.width - dotWidth, y: 0)
    }

    func updateNewFrame(_ frame: CGRect) {
        resizeView.frame = frame
    }

    @objc private func resizePanGesture(_ sender: NSPanGestureRecognizer) {
        sender.location(in: resizeView)

        let translation = sender.translation(in: resizeView)
        switch sender.state {
        case .began:
            originalFrame = frame
            resizeFrame = resizeView.frame
            resizeType = getResizeType(at: sender.location(in: resizeView))
        case .changed:
            resizeView(for: resizeType, with: translation)
        case .ended:
            resizeFrame = resizeView.frame
            newFrame = nil
            let rect = NSRect(x: frame.origin.x + parentPadding,
                              y: frame.origin.y + parentPadding,
                              width: frame.width - (2 * parentPadding),
                              height: frame.height - (2 * parentPadding))
            path = NSBezierPath(roundedRect: rect,
                                xRadius: 2,
                                yRadius: 2)
        default:
            resizeType = .none
        }
    }

    private func resizeView(for type: ResizeType, with translation: CGPoint) {
        var newFrame = newFrame ?? resizeFrame
        switch type {
        case .top:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            print("TOP \(resizeFrame) --- \(translation.y) -- \(newHeight) ")
            let newY = resizeFrame.origin.y + translation.y
            newFrame = .init(x: resizeFrame.origin.x,
                             y: newY,
                             width: resizeFrame.size.width,
                             height: newHeight)
        case .bottom:
            print("BOTTOM")
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            newFrame = .init(x: resizeFrame.origin.x, y: resizeFrame.origin.y, width: resizeFrame.size.width, height: newHeight)
        case .left:
            print("LEFT")
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newX = resizeFrame.maxX - newWidth
            newFrame = .init(x: newX, y: resizeFrame.origin.y, width: newWidth, height: resizeFrame.size.height)
        case .right:
            print("RIGHT")
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            newFrame = .init(x: resizeFrame.origin.x, y: resizeFrame.origin.y, width: newWidth, height: resizeFrame.size.height)
        case .topLeft:
            print("TOP LEFT")
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newY = resizeFrame.maxY - newHeight
            let newX = resizeFrame.maxX - newWidth
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .topRight:
            print("TOP RIGHT")
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            let newX = resizeFrame.origin.x
            let newY = resizeFrame.maxY - newHeight
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .bottomLeft:
            print("BOTTOM LEFT")
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newX = resizeFrame.maxX - newWidth
            let newY = resizeFrame.origin.y
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .bottomRight:
            print("BOTTOM RIGHT")
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            let newY = resizeFrame.origin.y
            let newX = resizeFrame.origin.x
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        default:
            break
        }
        frame = CGRect(x: originalFrame.origin.x + (newFrame.origin.x - childPadding),
                       y: originalFrame.origin.y + (newFrame.origin.y - childPadding),
                       width: newFrame.size.width + (2 * childPadding),
                       height: newFrame.size.height + (2 * childPadding))
        layoutFrame()
    }
}

extension RenderableRect {
    func getResizeType(at point: NSPoint) -> ResizeType {
        let sensitiveArea: CGFloat = dotWidth // Width of the sensitive area for resize
        if point.y < sensitiveArea {
            if point.x < sensitiveArea {
                return .topLeft
            } else if point.x > resizeView.bounds.width - sensitiveArea {
                return .topRight
            } else {
                return .top
            }
        } else if point.y > resizeView.bounds.height - sensitiveArea {
            if point.x < sensitiveArea {
                return .bottomLeft
            } else if point.x > resizeView.bounds.width - sensitiveArea {
                return .bottomRight
            } else {
                return .bottom
            }
        } else if point.x < sensitiveArea {
            return .left
        } else if point.x > resizeView.bounds.width - sensitiveArea {
            return .right
        } else {
            return .none
        }
    }
}
