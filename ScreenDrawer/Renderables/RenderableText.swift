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
    }

    var font: NSFont = FontFamily.monoton.font(size: 30) {
        didSet {
            textView.font = font
        }
    }

    var isHighlight: Bool = true
    var origin: CGPoint

    override var actionName: String {
        Copy("renderable.type.text")
    }

    required init(origin: CGPoint) {
        self.origin = origin
        super.init(path: NSBezierPath())
        lineWidth = 1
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
        textView.font = font
        addSubview(textView)
        textView.becomeFirstResponder()
    }

    override func mouseMoved(to point: CGPoint) {
        super.mouseMoved(to: point)
        path = NSBezierPath(roundedRect: NSRect.from(start: origin, diagonallyOpposite: point), xRadius: 2, yRadius: 2)
        let frame = NSRect.from(start: origin, diagonallyOpposite: point)
        setFrameSize(frame.size)
        setFrameOrigin(frame.origin)
    }

    override func translate(by distance: CGPoint) {
        super.translate(by: distance)
        origin.x += distance.x
        origin.y += distance.y
    }
}
