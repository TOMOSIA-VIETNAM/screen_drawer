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

final class RadioButtonGroupTests: XCTestCase {
    private typealias IntButton = BaseRadioButton<Int>
    private typealias IntGroup = RadioButtonGroup<Int, IntButton>

    private func makeGroup(_ items: [Int] = [10, 20, 30]) -> IntGroup {
        IntGroup(options: items.map { IntButton(item: $0) })
    }

    private func states(_ group: IntGroup) -> [IntButton.State] {
        group.buttons.map { $0.radioState }
    }

    func test_init_selectsFirstItem_andStacksButtonsTargetingGroup() {
        let group = makeGroup()

        XCTAssertEqual(group.selectedItem.value, 10)
        XCTAssertEqual(group.buttons.map { $0.representedItem }, [10, 20, 30])
        XCTAssertEqual(group.stack.arrangedSubviews, group.buttons as [NSView])
        XCTAssertTrue(group.stack.superview === group)
        XCTAssertEqual(group.stack.orientation, .vertical)
        XCTAssertEqual(group.stack.spacing, 15)
        group.buttons.forEach {
            XCTAssertTrue($0.target === group)
            XCTAssertNotNil($0.action)
        }
        XCTAssertEqual(states(group), [.normal, .normal, .normal])
    }

    func test_selectItemIndex_selectsThatButtonOnly() {
        let group = makeGroup()
        var received: [Int] = []
        group.selectedItem.value(self) { received.append($0) }

        group.select(item: 2)

        XCTAssertEqual(group.selectedItem.value, 30)
        XCTAssertEqual(states(group), [.normal, .normal, .selected])
        XCTAssertEqual(received, [10, 30])
    }

    func test_clickingButton_selectsIt() {
        let group = makeGroup()
        group.select(item: 0)

        group.buttons[1].performClick(nil)

        XCTAssertEqual(group.selectedItem.value, 20)
        XCTAssertEqual(states(group), [.normal, .selected, .normal])
    }

    func test_deselectAll_setsItem_andClearsEverySelection() {
        let group = makeGroup()
        group.select(item: 1)

        group.deselectAll(item: 99)

        XCTAssertEqual(group.selectedItem.value, 99)
        XCTAssertEqual(states(group), [.normal, .normal, .normal])
    }

    func test_selectShape_presentShape_selectsIt() {
        let group = RadioButtonGroup<DrawingViewModel.Shape, ShapeRadioButton>(options: [
            ShapeRadioButton(item: .arrow), ShapeRadioButton(item: .rect), ShapeRadioButton(item: .text),
        ])

        group.select(DrawingViewModel.Shape.text)

        XCTAssertEqual(group.selectedItem.value, .text)
        XCTAssertEqual(group.buttons.map { $0.radioState }, [.normal, .normal, .selected])
    }

    func test_selectShape_absentShape_changesNothing() {
        let group = RadioButtonGroup<DrawingViewModel.Shape, ShapeRadioButton>(options: [
            ShapeRadioButton(item: .arrow), ShapeRadioButton(item: .rect),
        ])
        group.select(item: 1)

        group.select(DrawingViewModel.Shape.circle)

        XCTAssertEqual(group.selectedItem.value, .rect)
        XCTAssertEqual(group.buttons.map { $0.radioState }, [.normal, .selected])
    }

    /// `select(_:)` only knows how to compare shapes; other item types are never matched.
    func test_selectItem_nonShapeItems_changesNothing() {
        let group = makeGroup()
        group.select(item: 1)

        group.select(30)

        XCTAssertEqual(group.selectedItem.value, 20)
        XCTAssertEqual(states(group), [.normal, .selected, .normal])
    }

    func test_movedToWindow_installsOneTrackingArea() {
        let group = makeGroup()
        XCTAssertTrue(group.trackingAreas.isEmpty)
        let window = eMakeWindow()

        window.contentView?.addSubview(group)

        XCTAssertEqual(group.trackingAreas.count, 1)
        XCTAssertTrue(group.trackingAreas.first?.owner as AnyObject === group)
    }

    // MARK: Hover

    /// Group placed at the window's origin, laid out so buttons have real frames.
    private func makeLaidOutGroup() -> (IntGroup, NSWindow) {
        let group = makeGroup()
        let window = eMakeWindow()
        group.frame = NSRect(x: 0, y: 0, width: 35, height: 200)
        window.contentView?.addSubview(group)
        group.layoutSubtreeIfNeeded()
        return (group, window)
    }

    private func center(of button: NSView, in group: NSView) -> CGPoint {
        group.convert(CGPoint(x: button.frame.midX, y: button.frame.midY), to: nil)
    }

    func test_mouseMoved_overButton_hoversItOnly() {
        let (group, window) = makeLaidOutGroup()
        _ = window

        group.mouseMoved(with: eMouseEvent(.mouseMoved, at: center(of: group.buttons[1], in: group)))

        XCTAssertEqual(states(group), [.normal, .hover, .normal])
    }

    func test_mouseMoved_overSelectedButton_keepsItSelected() {
        let (group, window) = makeLaidOutGroup()
        _ = window
        group.select(item: 0)

        group.mouseMoved(with: eMouseEvent(.mouseMoved, at: center(of: group.buttons[0], in: group)))

        XCTAssertEqual(states(group), [.selected, .normal, .normal])
    }

    func test_mouseMoved_hoversButtonsAddedToStackOutsideGroup() {
        let (group, window) = makeLaidOutGroup()
        _ = window
        let extra = IntButton(item: 40)
        group.stack.addArrangedSubview(extra)
        group.frame.size.height = 260
        group.layoutSubtreeIfNeeded()

        group.mouseMoved(with: eMouseEvent(.mouseMoved, at: center(of: extra, in: group)))

        XCTAssertEqual(extra.radioState, .hover)
        XCTAssertEqual(states(group), [.normal, .normal, .normal])
    }

    func test_mouseExited_resetsHoveredButtonsToNormal() {
        let (group, window) = makeLaidOutGroup()
        _ = window
        group.select(item: 2)
        group.mouseMoved(with: eMouseEvent(.mouseMoved, at: center(of: group.buttons[0], in: group)))
        XCTAssertEqual(group.buttons[0].radioState, .hover)

        group.mouseExited(with: eMouseExitedEvent(at: CGPoint(x: 500, y: 500)))

        XCTAssertEqual(states(group), [.normal, .normal, .selected])
    }
}
