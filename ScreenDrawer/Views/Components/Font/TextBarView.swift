//
//  FontView.swift
//  ScreenDrawer
//
//  Created by Mac on 28/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa

enum TextAlignment: CaseIterable {
    case left
    case center
    case right

    var alignment: NSTextAlignment {
        switch self {
        case .left:
            return .left
        case .center:
            return .center
        case .right:
            return .right
        }
    }
}

class TextBarView: NSView {
    let textAlignmentRadioGroup = RadioButtonGroup(options: [
        TextAlignmentRadioButton(item: .left, title: ""),
        TextAlignmentRadioButton(item: .center, title: ""),
        TextAlignmentRadioButton(item: .right, title: ""),
    ])

    var textAlignment: TextAlignment = .left {
        didSet {
            textAlignmentRadioGroup.selectedItem.value = textAlignment
        }
    }

    var currentPoint: NSPoint = .zero

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        let panGesture = NSPanGestureRecognizer(target: self, action: #selector(handlePanGesture(gesture:)))
        addGestureRecognizer(panGesture)
        wantsLayer = true
        layer?.backgroundColor = Color.textBarBackground.cgColor
        layer?.cornerRadius = Constants.toolbarCornerRadius
        layer?.masksToBounds = true

        textAlignmentRadioGroup.stack.orientation = .horizontal
        textAlignmentRadioGroup.stack.spacing = 5
        textAlignmentRadioGroup.translatesAutoresizingMaskIntoConstraints = false

        addSubview(textAlignmentRadioGroup)
        NSLayoutConstraint.activate(
            textAlignmentRadioGroup.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            textAlignmentRadioGroup.leftAnchor.constraint(equalTo: leftAnchor, constant: 8),
            textAlignmentRadioGroup.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            textAlignmentRadioGroup.rightAnchor.constraint(equalTo: rightAnchor, constant: -8)
        )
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
            currentPoint = point
        default:
            break
        }
    }
}
