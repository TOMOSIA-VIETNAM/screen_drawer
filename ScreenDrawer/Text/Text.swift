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

final class Text: AttributedStringGenerator {

    private(set) var _font: NSFont = .systemFont(ofSize: 12)
    private(set) var _color: NSColor = .black
    private(set) var _link: URL?

    let string: String

    var attributes: [NSAttributedString.Key : Any] {

        var attributes: [NSAttributedString.Key : Any] = [
            .font : _font,
            .foregroundColor: _color
        ]

        if let link = _link {
            attributes[.link] = link
        }

        return attributes
    }

    var attributedString: NSAttributedString {

        let attributedString = NSMutableAttributedString(
            string: string,
            attributes: attributes
        )

        return attributedString.copy() as! NSAttributedString
    }

    init(_ string: String) {
        self.string = string
    }

    convenience init(copy string: String) {
        self.init(Copy(string))
    }

    convenience init?(_ string: String?) {
        guard let string = string else { return nil }
        self.init(string)
    }

    func font(_ font: NSFont) -> Self {
        _font = font
        return self
    }

    func color(_ color: NSColor) -> Self {
        _color = color
        return self
    }

    func link(_ link: URL) -> Self {
        _link = link
        return self
    }

}

final class TextComposition: AttributedStringGenerator {

    let attributedString: NSAttributedString
    let attributes: [NSAttributedString.Key : Any]

    init(_ a: NSAttributedString, _ b: NSAttributedString, _ attributes: [NSAttributedString.Key : Any]) {
        let s = (a.mutableCopy() as! NSMutableAttributedString)
        s.append(b)
        self.attributedString = s.copy() as! NSAttributedString
        self.attributes = attributes
    }

}
