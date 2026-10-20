//
//  ButtonGroup.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 14/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class RadioButtonGroup<Item, Button>: NSView where Button: RadioButton<Item> {
    let selectedItem: Watchable<Item>

    let stack: NSStackView = create {
        $0.orientation = .vertical
        $0.spacing = 15
    }

    let buttons: [Button]

    init(options: [Button]) {
        guard !options.isEmpty else { die() }

        buttons = options
        selectedItem = .init(options[0].representedItem)

        super.init(frame: .zero)

        options[0].radioState = .normal
        setup()
    }

    @available(*, unavailable)
    required init?(coder decoder: NSCoder) { die() }

    private func setup() {
        buttons.forEach({
            $0.target = self
            $0.action = #selector(pressed(button:))
            stack.addArrangedSubview($0)
        })

        addSubview(stack)

        NSLayoutConstraint.activate(
            stack.constraintsFillingSuperview()
        )
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        NSTrackingArea.setup(in: self)
    }

    func select(item index: Int) {
        pressed(button: buttons[index])
    }

    func deselectAll(item: Item) {
        selectedItem.value = item
        buttons.forEach({
            $0.radioState = .normal
        })
    }

    func select(_ item: Item) {
        let index = buttons.map({ button in
            button.representedItem
        }).firstIndex(where: { representedItem in
            if let item = item as? DrawingViewModel.Shape, let representedItem = representedItem as? DrawingViewModel.Shape {
                return representedItem == item
            }
            return false
        })
        if let index = index {
            select(item: index)
        }
    }

    @objc private func pressed(button: NSControl) {
        let button = button as! Button // Cannot be used in argument due to @objc

        buttons.forEach({
            if $0 == button {
                $0.radioState = .selected
                selectedItem.value = button.representedItem
            } else {
                $0.radioState = .normal
            }
        })
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        calculateStyles(location: event.locationInWindow)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        calculateStyles(location: event.locationInWindow)
    }

    private func calculateStyles(location: CGPoint) {
        let localCoordinateLocation = convert(location, from: nil)

        // Includes buttons added to the stack outside the radio group (e.g. save/record)
        stack.arrangedSubviews.compactMap({ $0 as? Button }).forEach({
            guard $0.radioState != .selected else { return }

            if $0.frame.contains(localCoordinateLocation) {
                $0.radioState = .hover
            } else {
                $0.radioState = .normal
            }
        })
    }
}
