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
import Foundation

final class RenderableText: Renderable {
    var textView: NSTextView = create {
        $0.textColor = NSColor.black
        $0.isEditable = false
        $0.string = Copy("renderable.text.default")
        $0.backgroundColor = .clear
        $0.wantsLayer = true
    }

    var font = Persistence.preferredFontFamily {
        didSet {
            updateFont()
        }
    }

    var size = Persistence.preferredTextSize {
        didSet {
            updateFont()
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
    /// `true` once the text has been positioned on the canvas; re-adding it (undo/redo) must keep its frame.
    var isPlaced = false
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

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        NSColorPanel.shared.close()
    }

    func setupUI() {
        wantsLayer = true
        let size = NSSize(width: 50, height: 50)
        setFrameSize(size)
        path = NSBezierPath(roundedRect: .init(origin: origin, size: size),
                            xRadius: 0, yRadius: 0)

        textView.layer?.borderColor = strokeColor?.cgColor
        textView.layer?.cornerRadius = 5
        textView.textContainerInset = NSSize(width: 4, height: 4)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = true
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.heightTracksTextView = false
        textView.textContainer?.size.width = 10000.0
        textView.maxSize = NSSize(width: 10000.0, height: 10000.0)
        textView.isRichText = false
        textView.delegate = self
        addSubview(textView)

        setFrameSize(textView.frame.size)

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
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.setFrameSize(self.textView.frame.size)
        }
    }

    // The frame follows the text view size, not the path, so skip the padded path-based frame of `Renderable`.
    override func mouseMoved(to point: CGPoint) { }

    override func translate(by distance: CGPoint) {
        frame.origin = frame.origin + distance
        path = NSBezierPath(roundedRect: frame, xRadius: 2, yRadius: 2)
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

    @objc func handleDoubleTapGesture(gesture: NSPanGestureRecognizer?) {
        textView.layer?.borderWidth = 2
        textView.isEditable = true
        textView.isSelectable = true
        isEditing = true
        window?.makeFirstResponder(textView)
        didBeginEditing?()
    }
}

extension RenderableText: NSTextViewDelegate {
    func textDidEndEditing(_ notification: Notification) {
        textView.layer?.borderWidth = 0
        textView.isEditable = false
        textView.isSelectable = false
        isEditing = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: .init(block: {
            self.didEndEditing?()
        }))
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        didBeginEditing?()
    }

    func textDidChange(_ notification: Notification) {
        guard let textView = notification.object as? NSTextView else { return }
        self.textView.setFrameOrigin(.zero)
        DispatchQueue.main.async { [weak self] in
            self?.setFrameSize(textView.frame.size)
            self?.layoutSubtreeIfNeeded()
        }
    }
}
