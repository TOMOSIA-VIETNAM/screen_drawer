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
        $0.isEditable = false
        $0.string = "Text"
        $0.isHidden = false
        $0.backgroundColor = .clear
        $0.wantsLayer = true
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

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        if isEditing {
        } else {
            NSCursor.openHand.push()
        }
    }

    var isHighlight: Bool = true
    var isEditing = false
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
        let panGesture = NSPanGestureRecognizer(target: self,
                                                action: #selector(handlePanGesture(gesture:)))
        textView.addGestureRecognizer(panGesture)

        let doubleClickGesture = NSClickGestureRecognizer(target: self,
                                                          action: #selector(handleDoubleTapGesture(gesture:)))
        doubleClickGesture.numberOfClicksRequired = 2
        textView.addGestureRecognizer(doubleClickGesture)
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

    @objc private func handlePanGesture(gesture: NSPanGestureRecognizer) {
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

    @objc private func handleDoubleTapGesture(gesture: NSPanGestureRecognizer) {
        textView.isEditable = true
        isEditing = true
        window?.makeFirstResponder(textView)
        didBeginEditing?()
    }
}

extension RenderableText: NSTextViewDelegate {
    func textDidEndEditing(_ notification: Notification) {
        didEndEditing?()
        textView.isEditable = false
        isEditing = false
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        didBeginEditing?()
    }

    func textDidChange(_ notification: Notification) {
    }
}
