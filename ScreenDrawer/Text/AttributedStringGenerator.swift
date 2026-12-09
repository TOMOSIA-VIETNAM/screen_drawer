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

import Foundation

protocol AttributedStringGenerator {
    var attributedString: NSAttributedString { get }
    var attributes: [NSAttributedString.Key : Any] { get }
}

extension AttributedStringGenerator {

    var attributes: [NSAttributedString.Key : Any] {
        return [:]
    }

}

func +(a: AttributedStringGenerator, b: AttributedStringGenerator) -> TextComposition {
    var newAttributes = a.attributes
    b.attributes.forEach({ newAttributes[$0.0] = $0.1 })
    return TextComposition(a.attributedString, b.attributedString, newAttributes)
}
