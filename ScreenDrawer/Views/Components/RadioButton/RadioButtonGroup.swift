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
