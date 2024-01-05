//
//  ScreenshotAreaView.swift
//  ScreenDrawer
//
//  Created by kii on 04/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class ScreenshotAreaView: NSView, Watcher {
    private let borderWidth: CGFloat = 10
    private let initFrame: CGRect = .init(x: 200, y: 200, width: 500, height: 500)
    private var currentPoint: NSPoint = .zero
    private var resizeFrame: CGRect = .zero
    private var areaFrame: CGRect = .zero

    var resizeType: ResizeType = .none

    enum ResizeType {
        case none, top, bottom, left, right, topLeft, topRight, bottomLeft, bottomRight
    }

    var areaView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var resizeView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var leftBottomDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var leftCenterDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var leftTopDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var rightBottomDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var rightCenterDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var rightTopDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var bottomCenterDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var topCenterDotView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        die()
    }

    private func setup() {
        resizeFrame = .init(origin: initFrame.offsetBy(dx: -borderWidth, dy: -borderWidth).origin,
                            size: .init(width: initFrame.width + borderWidth, height: initFrame.height + borderWidth))
        areaFrame = .init(origin: initFrame.offsetBy(dx: borderWidth, dy: borderWidth).origin,
                          size: .init(width: initFrame.width - borderWidth, height: initFrame.height - borderWidth))

        wantsLayer = true
        layer?.masksToBounds = true

        let panGesture = NSPanGestureRecognizer(target: self, action: #selector(didSelectPanGesture(gesture:)))
        areaView.addGestureRecognizer(panGesture)
        areaView.wantsLayer = true
        areaView.layer?.masksToBounds = true
        areaView.layer?.cornerRadius = 5
        areaView.frame = areaFrame

        let resizePanGesture = NSPanGestureRecognizer(target: self, action: #selector(resizePanGesture))
        resizeView.addGestureRecognizer(resizePanGesture)
        resizeView.wantsLayer = true
        resizeView.layer?.borderWidth = borderWidth + 1
        resizeView.layer?.borderColor = NSColor.white.withAlphaComponent(0).cgColor
        resizeView.frame = resizeFrame

        addSubview(resizeView)
        addSubview(areaView)

        leftBottomDotView = createDotView()
        leftCenterDotView = createDotView()
        leftTopDotView = createDotView()
        bottomCenterDotView = createDotView()
        topCenterDotView = createDotView()
        rightBottomDotView = createDotView()
        rightCenterDotView = createDotView()
        rightTopDotView = createDotView()

        leftBottomDotView.frame.origin = .init(x: 0, y: 0)

        resizeView.addSubview(leftBottomDotView)
        resizeView.addSubview(leftCenterDotView)
        resizeView.addSubview(leftTopDotView)
        resizeView.addSubview(bottomCenterDotView)
        resizeView.addSubview(topCenterDotView)

        resizeView.addSubview(rightTopDotView)
        resizeView.addSubview(rightCenterDotView)
        resizeView.addSubview(rightBottomDotView)
    }

    override func layout() {
        super.layout()
        let frame = resizeView.frame
        areaView.frame = CGRect(x: frame.origin.x + borderWidth,
                                y: frame.origin.y + borderWidth,
                                width: frame.size.width - borderWidth * 2,
                                height: frame.size.height - borderWidth * 2)
        updateDashBorder()
        updateDotView(frame)
    }

    func updateDashBorder() {
        resizeView.layer?.sublayers?.forEach({ layer in
            if layer as? CAShapeLayer != nil {
                layer.removeFromSuperlayer()
            }
        })
        resizeView.addDashedBorder(color: .gray,
                                   lineWidth: 3,
                                   offset: .init(x: borderWidth, y: borderWidth))
    }

    func updateDotView(_ frame: CGRect) {
        leftCenterDotView.frame.origin = .init(x: 0, y: frame.height / 2)
        leftTopDotView.frame.origin = .init(x: 0, y: frame.height - borderWidth)
        bottomCenterDotView.frame.origin = .init(x: frame.width / 2, y: 0)
        topCenterDotView.frame.origin = .init(x: frame.width / 2, y: frame.height - borderWidth)
        rightTopDotView.frame.origin = .init(x: frame.width - borderWidth, y: frame.height - borderWidth)
        rightCenterDotView.frame.origin = .init(x: frame.width - borderWidth, y: frame.height / 2)
        rightBottomDotView.frame.origin = .init(x: frame.width - borderWidth, y: 0)
    }

    func createDotView() -> NSView {
        let dotView = NSView()
        dotView.wantsLayer = true
        dotView.translatesAutoresizingMaskIntoConstraints = false
        dotView.layer?.backgroundColor = NSColor.gray.cgColor
        dotView.layer?.cornerRadius = 6
        dotView.layer?.borderWidth = 1
        dotView.layer?.borderColor = NSColor.white.cgColor
        dotView.frame.size = .init(width: 10, height: 10)
        return dotView
    }

    @objc private func didSelectPanGesture(gesture: NSPanGestureRecognizer) {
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

            let newAreaOrigin = areaFrame.origin + transition
            areaFrame.origin = newAreaOrigin
            areaView.frame.origin = newAreaOrigin

            currentPoint = point
        default:
            break
        }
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
        default:
            resizeType = .none
        }
    }

    func resizeView(for type: ResizeType, with translation: CGPoint) {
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
            let newY = resizeFrame.origin.x
            let newX = resizeFrame.origin.y
            resizeView.frame = .init(x: newX, y: newY, width: newWidth, height: newHeight)
        default:
            break
        }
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
