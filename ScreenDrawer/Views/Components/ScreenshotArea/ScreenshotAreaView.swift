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

enum ResizeType {
    case none, top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight
}

class ScreenshotAreaView: NSView, Watcher {
    let borderWidth: CGFloat = 10
    private let initFrame: CGRect = .zero
    private var currentPoint: NSPoint = .zero
    var resizeFrame: CGRect = .zero
    var areaFrame: CGRect = .zero
    /// Sent when a move or resize drag ends, so the new selection can be remembered
    let selectionChanged: Handler<Void> = .init()

    var backgroundView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var resizeType: ResizeType = .none

    var areaView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var resizeView: ResizeView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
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

    let panGesture: NSPanGestureRecognizer = create {
        $0.action = #selector(handlePanGesture(gesture:))
    }

    let resizePanGesture: NSPanGestureRecognizer = create {
        $0.action = #selector(resizePanGesture(_:))
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.masksToBounds = true
        panGesture.target = self
        areaView.addGestureRecognizer(panGesture)
        areaView.wantsLayer = true
        areaView.layer?.masksToBounds = true
        areaView.layer?.cornerRadius = 5
        areaView.frame = areaFrame

        resizePanGesture.target = self
        resizeView.addGestureRecognizer(resizePanGesture)
        resizeView.wantsLayer = true
        resizeView.layer?.borderWidth = borderWidth + 1
        resizeView.layer?.borderColor = NSColor.white.withAlphaComponent(0).cgColor
        resizeView.frame = resizeFrame

        backgroundView.wantsLayer = true
        backgroundView.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.5).cgColor
        addSubview(backgroundView)

        addSubview(resizeView)
        addSubview(areaView)

        leftBottomDotView.frame.origin = .init(x: 0, y: 0)

        resizeView.addSubview(leftBottomDotView)
        resizeView.addSubview(leftCenterDotView)
        resizeView.addSubview(leftTopDotView)
        resizeView.addSubview(bottomCenterDotView)
        resizeView.addSubview(topCenterDotView)
        resizeView.addSubview(rightTopDotView)
        resizeView.addSubview(rightCenterDotView)
        resizeView.addSubview(rightBottomDotView)
        // Drawing inside the area is the default; only the area action turns moving and resizing on
        disableGesture(true)
    }

    func updateNewFrame(_ frame: CGRect) {
        resizeFrame = .init(origin: frame.offsetBy(dx: -borderWidth / 2,
                                                   dy: -borderWidth / 2).origin,
                            size: .init(width: frame.width + borderWidth,
                                        height: frame.height + borderWidth))
        resizeView.frame = resizeFrame
    }

    /// The selection including its resize border. Pass it to `restore(selectionFrame:)` to recreate the same area.
    var selectionFrame: CGRect {
        resizeView.frame
    }

    /// The bright hole in the dimmed background: what is drawn in, captured and recorded
    var captureFrame: CGRect {
        selectionFrame.insetBy(dx: borderWidth / 2, dy: borderWidth / 2)
    }

    func restore(selectionFrame frame: CGRect) {
        resizeFrame = frame
        resizeView.frame = frame
        needsLayout = true
    }

    override func layout() {
        super.layout()
        backgroundView.frame = self.frame
        layoutSelection()
    }

    /// Places the inner area, dashed border, handles and background hole around `resizeView`'s frame
    private func layoutSelection() {
        let frame = resizeView.frame
        areaFrame = frame
        areaView.frame = CGRect(x: frame.origin.x + borderWidth,
                                y: frame.origin.y + borderWidth,
                                width: frame.size.width - borderWidth * 2,
                                height: frame.size.height - borderWidth * 2)
        updateDashBorder()
        updateDotView(frame)
        backgroundView.addHoleView(frame: captureFrame)
    }

    /// Whether drags move and resize the selection (the area action) instead of drawing inside it (a shape tool)
    var isEditing: Bool {
        panGesture.isEnabled
    }

    /// Whether a window point falls inside the area that is captured
    func areaContains(windowPoint: NSPoint) -> Bool {
        captureFrame.contains(convert(windowPoint, from: nil))
    }

    func disableGesture(_ isDisable: Bool) {
        panGesture.isEnabled = !isDisable
        resizePanGesture.isEnabled = !isDisable
        resizeView.canChangeCursor = !isDisable
    }

    private func updateDashBorder() {
        resizeView.layer?.sublayers?.forEach({ layer in
            if layer as? CAShapeLayer != nil {
                layer.removeFromSuperlayer()
            }
        })
        resizeView.addDashedBorder(color: .gray,
                                   lineWidth: 1,
                                   offset: .init(x: borderWidth, y: borderWidth))
    }

    private func updateDotView(_ frame: CGRect) {
        leftCenterDotView.frame.origin = .init(x: 0, y: frame.height / 2)
        leftTopDotView.frame.origin = .init(x: 0, y: frame.height - borderWidth)
        bottomCenterDotView.frame.origin = .init(x: frame.width / 2, y: 0)
        topCenterDotView.frame.origin = .init(x: frame.width / 2, y: frame.height - borderWidth)
        rightTopDotView.frame.origin = .init(x: frame.width - borderWidth, y: frame.height - borderWidth)
        rightCenterDotView.frame.origin = .init(x: frame.width - borderWidth, y: frame.height / 2)
        rightBottomDotView.frame.origin = .init(x: frame.width - borderWidth, y: 0)
    }

    @objc private func handlePanGesture(gesture: NSPanGestureRecognizer) {
        gesture.location(in: areaView)

        let point = gesture.location(in: self) as CGPoint
        switch gesture.state {
        case .began:
            currentPoint = point
        case .changed:
            let transition = point - currentPoint

            let newResizeOrigin = resizeFrame.origin + transition
            resizeView.frame.origin = newResizeOrigin
            resizeFrame.origin = newResizeOrigin
            // Keeps the inner area inset inside the border and moves the background hole with it
            layoutSelection()

            currentPoint = point
        case .ended:
            selectionChanged.send()
        default:
            break
        }
    }

    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        window?.makeFirstResponder(self)
    }

    @objc private func resizePanGesture(_ sender: NSPanGestureRecognizer) {
        sender.location(in: resizeView)
        let translation = sender.translation(in: resizeView)
        switch sender.state {
        case .began:
            resizeFrame = resizeView.frame
            resizeType = getResizeType(at: sender.location(in: resizeView))
        case .changed:
            resizeView(for: resizeType, with: translation)
        case .ended:
            resizeFrame = resizeView.frame
            selectionChanged.send()
        default:
            resizeType = .none
        }
    }

    private func resizeView(for type: ResizeType, with translation: CGPoint) {
        switch type {
        case .top:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newY = resizeFrame.maxY - newHeight
            resizeView.frame = .init(x: resizeFrame.origin.x, y: newY, width: resizeFrame.size.width, height: newHeight)
        case .bottom:
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            resizeView.frame = .init(x: resizeFrame.origin.x, y: resizeFrame.origin.y, width: resizeFrame.size.width, height: newHeight)
        case .left:
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newX = resizeFrame.maxX - newWidth
            resizeView.frame = .init(x: newX, y: resizeFrame.origin.y, width: newWidth, height: resizeFrame.size.height)
        case .right:
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            resizeView.frame = .init(x: resizeFrame.origin.x, y: resizeFrame.origin.y, width: newWidth, height: resizeFrame.size.height)
        case .topLeft:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newY = resizeFrame.maxY - newHeight
            let newX = resizeFrame.maxX - newWidth
            resizeView.frame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .topRight:
            let newHeight = max(resizeFrame.size.height - translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            let newX = resizeFrame.origin.x
            let newY = resizeFrame.maxY - newHeight
            resizeView.frame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .bottomLeft:
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width - translation.x, 50.0)
            let newX = resizeFrame.maxX - newWidth
            let newY = resizeFrame.origin.y
            resizeView.frame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        case .bottomRight:
            let newHeight = max(resizeFrame.size.height + translation.y, 50.0)
            let newWidth = max(resizeFrame.size.width + translation.x, 50.0)
            let newY = resizeFrame.origin.y
            let newX = resizeFrame.origin.x
            resizeView.frame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        default:
            return
        }
        // Setting the frame does not lay out this view again: without it the captured area would keep its old frame
        layoutSelection()
    }
}

extension ScreenshotAreaView {
    func getResizeType(at point: NSPoint) -> ResizeType {
        let sensitiveArea: CGFloat = borderWidth // Width of the sensitive area for resize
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
