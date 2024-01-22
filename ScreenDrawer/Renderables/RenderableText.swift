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

    required init?(coder: NSCoder) {
        die()
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        NSColorPanel.shared.close()
    }

    func setupUI() {
        wantsLayer = true
        let size = NSSize(width: 1000, height: 100)
        setFrameSize(size)
        path = NSBezierPath(roundedRect: .init(origin: origin, size: size),
                            xRadius: 0, yRadius: 0)
        textView.frame = NSRect(origin: .zero, size: size)
        textView.delegate = self
        addSubview(textView)
        updateFont()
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
        textView.sizeToFit()
        textView.setFrameOrigin(.zero)
        setFrameSize(textView.frame.size)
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
        textView.isSelectable = true
        isEditing = true
        window?.makeFirstResponder(textView)
        didBeginEditing?()
    }
}

extension RenderableText: NSTextViewDelegate {
    func textDidEndEditing(_ notification: Notification) {
        didEndEditing?()
        textView.isEditable = false
        textView.isSelectable = false
        isEditing = false
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        didBeginEditing?()
    }

    func textDidChange(_ notification: Notification) {
        guard let textView = notification.object as? NSTextView else { return }
        self.textView.setFrameOrigin(.zero)
        setFrameSize(textView.frame.size)
    }
}
