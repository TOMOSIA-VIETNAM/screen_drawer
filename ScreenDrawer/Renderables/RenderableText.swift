//
//  RenderableRect.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 11/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa
import Foundation

final class RenderableText: Renderable {
    var textView: NSTextView = create {
        $0.textColor = NSColor.black
        $0.isEditable = true
        $0.string = "Text"
        $0.isHidden = false
        $0.backgroundColor = .clear
        $0.wantsLayer = true
    }

    var imageView: NSImageView = create {
        $0.image = NSImage(named: "iconMove")
        $0.frame = CGRect(x: 0, y: 0, width: 25, height: 25)
    }

    var font: FontFamily = Constants.defaultFontFamily {
        didSet {
            updateFont()
        }
    }

    var size = Constants.defaultFontSize {
        didSet {
            updateFont()
        }
    }

    var textAlign: TextAlignment = .left {
        didSet {
            textView.alignment = textAlign.alignment
        }
    }

    var isHighlight: Bool = true
    var origin: CGPoint
    var currentPoint: NSPoint = .zero

    override var strokeColor: NSColor? {
        didSet {
            if let strokeColor = strokeColor {
                textView.textColor = strokeColor
                textView.layer?.borderColor = strokeColor.cgColor
            }
        }
    }

    var didBeginEditing: (() -> Void)?
    var didEndEditing: (() -> Void)?

    override var actionName: String {
        Copy("renderable.type.text")
    }

    required init(origin: CGPoint) {
        self.origin = origin
        super.init(path: NSBezierPath())
        lineWidth = 0.01
        setupUI()
        NSTrackingArea.setup(in: self)
    }
    
    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        NSColorPanel.shared.close()
    }

    override func render() {
        super.render()
        textView.frame = bounds
    }

    required init?(coder: NSCoder) {
        die()
    }

    override func layout() {
        super.layout()
        textView.frame = bounds
    }

    func setupUI() {
        wantsLayer = true
        textView.layer?.borderWidth = 1
        textView.layer?.borderColor = strokeColor?.cgColor
        textView.delegate = self
        updateFont()
        addSubview(textView)
        addSubview(imageView)
        let panGesture = NSPanGestureRecognizer(target: self,
                                                action: #selector(didSelectPanGesture(gesture:)))
        imageView.addGestureRecognizer(panGesture)
    }

    private func updateFont() {
        textView.font = font.font(size: CGFloat(size))
    }

    override func mouseMoved(to point: CGPoint) {
        super.mouseMoved(to: point)
        path = NSBezierPath(roundedRect: NSRect.from(start: origin,
                                                     diagonallyOpposite: point),
                            xRadius: 2,
                            yRadius: 2)
        let frame = NSRect.from(start: origin, diagonallyOpposite: point)
        setFrameSize(frame.size)
        setFrameOrigin(frame.origin)
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        origin.x += distance.x
        origin.y += distance.y
    }

    @objc private func didSelectPanGesture(gesture: NSPanGestureRecognizer) {
        let point = gesture.location(in: superview) as CGPoint
        switch gesture.state {
        case .began:
            currentPoint = point
        case .changed:
            let transition = point - currentPoint
            let origin = frame.origin
            frame.origin = origin + transition
            path = NSBezierPath(roundedRect: frame, xRadius: 2, yRadius: 2)
            currentPoint = point
        default:
            break
        }
    }
}

extension RenderableText: NSTextViewDelegate {
    func textDidEndEditing(_ notification: Notification) {
        didEndEditing?()
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        didBeginEditing?()
    }

    func textDidChange(_ notification: Notification) {
    }
}
