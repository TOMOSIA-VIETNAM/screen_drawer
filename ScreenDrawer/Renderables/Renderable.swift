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

class Renderable: NSView {
    var path: NSBezierPath
    var strokeColor: NSColor? = .white
    var fillColor: NSColor?
    var lineWidth: CGFloat = 3

    /// Numbered badge attached to this drawing (see `Persistence.autoNumberSteps`). It travels with the drawing.
    var stepBadge: RenderableStep?

    /// 1 is fully visible, 0 invisible; the canvas draws the whole drawing at this opacity (fade-out ink)
    var opacity: CGFloat = 1

    // i.e. should this be rendered as if Shift were held down?
    var isModified = false

    /// For the Undo menu
    var actionName: String { die() } // unreachable: abstract, every subclass overrides it

    /// If the receiver has recieved a `mouseMoved(to:)` call since the last time `render()` was called, this will be `true`
    private(set) var didUpdateSinceLastRender = false

    var autoRespondsToFill: Bool { true }

    init(path: NSBezierPath) {
        self.path = path
        super.init(frame: .zero)
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    func render() {
        let path = pathToRender()
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.miterLimit = -10
        path.flatness = 0.3
        fillColor?.setFill()
        strokeColor?.setStroke()

        if fillColor != nil, autoRespondsToFill {
            path.fill()
        }

        if strokeColor != nil {
            path.lineWidth = lineWidth
            path.stroke()
        }

        if let badge = stepBadge {
            // The badge sets its own colours (and its digit changes the fill colour); subclasses such as the arrow
            // still draw with the colours set above after this returns, so keep them out of each other's way
            NSGraphicsContext.saveGraphicsState()
            badge.render()
            NSGraphicsContext.restoreGraphicsState()
        }

        didUpdateSinceLastRender = false
    }

    func mouseMoved(to point: CGPoint) {
        let pathBounds = path.bounds
        let frame = CGRect(x: pathBounds.origin.x - parentPadding,
                           y: pathBounds.origin.y - parentPadding,
                           width: pathBounds.size.width + (2 * parentPadding),
                           height: pathBounds.size.height + (2 * parentPadding))
        setFrameOrigin(frame.origin)
        setFrameSize(frame.size)
        layoutFrame()

        didUpdateSinceLastRender = true
    }

    func translate(by distance: CGPoint) {
        stepBadge?.translate(by: distance)
        path.transform(using: AffineTransform(translationByX: distance.x, byY: distance.y))

        let pathBounds = path.bounds
        let frame = CGRect(x: pathBounds.origin.x - parentPadding,
                           y: pathBounds.origin.y - parentPadding,
                           width: pathBounds.size.width + (2 * parentPadding),
                           height: pathBounds.size.height + (2 * parentPadding))
        setFrameOrigin(frame.origin)
        didUpdateSinceLastRender = true
    }

    func resize(rect: CGRect) {
        didUpdateSinceLastRender = true
    }

    func pathToRender() -> NSBezierPath {
        path
    }

    func intersects(point: CGPoint) -> Bool {
        path.contains(point)
    }

    var resizeFrame: CGRect = .zero
    var parentPadding: CGFloat = 30
    private var resizeType: ResizeType = .none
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

    var leftBottomDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var leftCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var leftTopDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var rightBottomDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var rightCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var rightTopDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var bottomCenterDotView: DotView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var topCenterDotView: DotView = create {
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
    }

    func layoutFrame() {
        let point: NSPoint = .init(x: childPadding, y: childPadding)
        let frame = CGRect(x: point.x,
                           y: point.y,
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
            resize(rect: rect)
        default:
            resizeType = .none
        }
    }

    private func resizeView(for type: ResizeType, with translation: CGPoint) {
        var newFrame = newFrame ?? resizeFrame
        switch type {
        case .top:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newY = resizeFrame.origin.y + translation.y
            newFrame = .init(x: resizeFrame.origin.x,
                             y: newY,
                             width: resizeFrame.size.width,
                             height: newHeight)
        case .bottom:
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            newFrame = .init(x: resizeFrame.origin.x, y: resizeFrame.origin.y, width: resizeFrame.size.width, height: newHeight)
        case .left:
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newX = resizeFrame.maxX - newWidth
            newFrame = .init(x: newX, y: resizeFrame.origin.y, width: newWidth, height: resizeFrame.size.height)
        case .right:
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            newFrame = .init(x: resizeFrame.origin.x, y: resizeFrame.origin.y, width: newWidth, height: resizeFrame.size.height)
        case .topLeft:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newY = resizeFrame.maxY - newHeight
            let newX = resizeFrame.maxX - newWidth
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .topRight:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            let newX = resizeFrame.origin.x
            let newY = resizeFrame.maxY - newHeight
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .bottomLeft:
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newX = resizeFrame.maxX - newWidth
            let newY = resizeFrame.origin.y
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .bottomRight:
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            let newY = resizeFrame.origin.y
            let newX = resizeFrame.origin.x
            newFrame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        default:
            break
        }

        let newPoint = NSPoint(x: originalFrame.origin.x + (newFrame.origin.x - childPadding),
                               y: originalFrame.origin.y + (newFrame.origin.y - childPadding))

        let maxSize = max(newFrame.size.width, newFrame.size.height)

        if self is RenderableCircle {
            frame = CGRect(x: newPoint.x,
                           y: newPoint.y,
                           width: maxSize + (2 * childPadding),
                           height: maxSize + (2 * childPadding))
        } else {
            frame = CGRect(x: newPoint.x,
                           y: newPoint.y,
                           width: newFrame.size.width + (2 * childPadding),
                           height: newFrame.size.height + (2 * childPadding))
        }

        layoutFrame()
    }
}

extension Renderable {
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

    func midPoint(p0: CGPoint, p1: CGPoint) -> CGPoint {
        let x = (p0.x + p1.x) / 2
        let y = (p0.y + p1.y) / 2
        return CGPoint(x: x, y: y)
    }
}
