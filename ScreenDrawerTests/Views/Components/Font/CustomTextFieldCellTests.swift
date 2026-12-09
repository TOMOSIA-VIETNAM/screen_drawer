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

import XCTest
@testable import Screen_Draw

final class CustomTextFieldCellTests: XCTestCase {
    private let bounds = NSRect(x: 0, y: 0, width: 240, height: 100)

    private func makeField(cell: NSTextFieldCell) -> NSTextField {
        cell.stringValue = "WWW"
        cell.font = .systemFont(ofSize: 20)
        cell.textColor = .black
        cell.drawsBackground = false
        cell.isBordered = false
        cell.isEditable = true
        let field = NSTextField(frame: bounds)
        field.cell = cell
        return field
    }

    /// Vertical centre (in points from the top) of the dark pixels the field draws.
    private func inkCentreY(of field: NSTextField) throws -> CGFloat {
        let rep = try XCTUnwrap(field.bitmapImageRepForCachingDisplay(in: field.bounds))
        field.cacheDisplay(in: field.bounds, to: rep)
        var rows: [Int] = []
        for y in 0 ..< rep.pixelsHigh {
            let hasInk = (0 ..< rep.pixelsWide).contains { x in (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5 }
            if hasInk { rows.append(y) }
        }
        let first = try XCTUnwrap(rows.first), last = try XCTUnwrap(rows.last)
        let scale = CGFloat(rep.pixelsHigh) / field.bounds.height
        return CGFloat(first + last) / 2 / scale
    }

    func test_adjustedFrame_isOneLineHighAndCentredInTitleRect() {
        let cell = CustomTextFieldCell(textCell: "WWW")
        _ = makeField(cell: cell)
        let plainTitle = NSTextFieldCell(textCell: "WWW")
        plainTitle.font = cell.font
        let titleRect = plainTitle.titleRect(forBounds: bounds)
        let lineHeight = cell.cellSize(forBounds: bounds).height

        let adjusted = cell.adjustedFrame(toVerticallyCenterText: bounds)

        XCTAssertLessThan(lineHeight, bounds.height)
        XCTAssertEqual(adjusted.height, lineHeight, accuracy: 0.001)
        XCTAssertEqual(adjusted.minY, titleRect.minY + (titleRect.height - lineHeight) / 2, accuracy: 0.001)
        XCTAssertEqual(adjusted.minX, titleRect.minX, accuracy: 0.001)
        XCTAssertEqual(adjusted.width, titleRect.width, accuracy: 0.001)
    }

    func test_draw_rendersTextVerticallyCentred() throws {
        let centred = try inkCentreY(of: makeField(cell: CustomTextFieldCell(textCell: "")))
        let plain = try inkCentreY(of: makeField(cell: NSTextFieldCell(textCell: "")))

        XCTAssertEqual(centred, bounds.height / 2, accuracy: 6)
        XCTAssertLessThan(plain, bounds.height / 4, "a plain cell draws at the top, so the test can tell them apart")
    }

    func test_selectAndEdit_placeFieldEditorOnCentredLine() throws {
        let window = fHostWindow()
        let cell = CustomTextFieldCell(textCell: "")
        let field = makeField(cell: cell)
        window.contentView?.addSubview(field)
        let expected = cell.adjustedFrame(toVerticallyCenterText: field.bounds)

        let editor = try XCTUnwrap(window.fieldEditor(true, for: field))
        cell.select(withFrame: field.bounds, in: field, editor: editor, delegate: field, start: 0, length: 3)
        XCTAssertEqual(field.convert(editor.bounds, from: editor).minY, expected.minY, accuracy: 1)
        XCTAssertEqual(editor.selectedRange, NSRange(location: 0, length: 3))
        cell.endEditing(editor)

        cell.edit(withFrame: field.bounds, in: field, editor: editor, delegate: field, event: nil)
        XCTAssertEqual(field.convert(editor.bounds, from: editor).minY, expected.minY, accuracy: 1)
        XCTAssertEqual(editor.string, "WWW")
        cell.endEditing(editor)
    }
}
