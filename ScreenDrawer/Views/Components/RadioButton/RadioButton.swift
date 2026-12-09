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

class RadioButton<Item>: NSButton {

    enum State {
        case normal, hover, selected
    }

    let representedItem: Item

    var radioState: State = .normal {
        didSet { reloadStyle() }
    }

    init(item: Item, title: String = "") {
        self.representedItem = item
        super.init(frame: .zero)
        self.attributedTitle = Text(title).font(.boldButton).color(.black).attributedString
        isBordered = false
        setup()
        reloadStyle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { die() }

    func reloadStyle() {
//        Log(self, radioState, highlighted: radioState != .normal)

        switch radioState {
        case .normal: styleNormal()
        case .hover: styleHover()
        case .selected: styleSelected()
        }
    }

    func setup() { die() } // unreachable: abstract, every subclass overrides it

    func styleNormal() { die() } // unreachable: abstract, every subclass overrides it

    func styleHover() { die() } // unreachable: abstract, every subclass overrides it

    func styleSelected() { die() } // unreachable: abstract, every subclass overrides it

}
