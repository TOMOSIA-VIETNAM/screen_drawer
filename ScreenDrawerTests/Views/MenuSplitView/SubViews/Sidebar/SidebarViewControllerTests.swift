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

final class SidebarViewControllerTests: XCTestCase {

    private final class DelegateSpy: SidebarViewControllerDelegate {
        var received: [SidebarMenu] = []
        func onChangeSidebar(_ value: SidebarMenu) { received.append(value) }
    }

    private var sut: SidebarViewController!
    private var window: NSWindow!
    private var spy: DelegateSpy!

    override func setUp() {
        super.setUp()
        let storyboard = NSStoryboard(name: "Main", bundle: Bundle(for: SidebarViewController.self))
        sut = storyboard.instantiateController(withIdentifier: "SidebarViewController") as? SidebarViewController
        spy = DelegateSpy()
        sut.delegate = spy
        window = fHostWindow(size: NSSize(width: 200, height: 300))
        window.contentView = sut.view
        sut.sidebar.reloadData()
        sut.view.layoutSubtreeIfNeeded()
    }

    override func tearDown() {
        sut = nil
        window = nil
        spy = nil
        super.tearDown()
    }

    private var outline: NSOutlineView { sut.sidebar }

    private func rowColour(_ row: Int) -> NSColor? {
        outline.rowView(atRow: row, makeIfNecessary: false)?.backgroundColor
    }

    private func selectionNotification(_ object: Any?) -> Notification {
        Notification(name: NSOutlineView.selectionDidChangeNotification, object: object)
    }

    func test_storyboard_wiresOutlineToController() {
        XCTAssertTrue(outline.dataSource === sut)
        XCTAssertTrue(outline.delegate === sut)
        XCTAssertEqual(sut.rowBackgroundColor, .lightGray)
    }

    func test_dataSource_listsEveryMenuItemFlat() {
        XCTAssertEqual(sut.outlineView(outline, numberOfChildrenOfItem: nil), SidebarMenu.allCases.count)
        for (index, item) in SidebarMenu.allCases.enumerated() {
            XCTAssertEqual(sut.outlineView(outline, child: index, ofItem: nil) as? SidebarMenu, item)
            XCTAssertFalse(sut.outlineView(outline, isItemExpandable: item))
            XCTAssertEqual(sut.outlineView(outline, heightOfRowByItem: item), 22)
        }
        XCTAssertEqual(outline.numberOfRows, SidebarMenu.allCases.count)
    }

    func test_viewFor_menuItem_showsTitleAndIcon() throws {
        let cell = try XCTUnwrap(sut.outlineView(outline, viewFor: nil, item: SidebarMenu.about) as? NSTableCellView)
        XCTAssertEqual(cell.textField?.stringValue, Copy("sidebar.about"))
        XCTAssertEqual(cell.textField?.textColor, .black)
        XCTAssertEqual(cell.imageView?.image?.name(), "iconAbout")
    }

    func test_viewFor_otherItem_returnsNil() {
        XCTAssertNil(sut.outlineView(outline, viewFor: nil, item: "not a menu item"))
    }

    func test_didAddRowView_removesDefaultSelectionHighlight() {
        let rowView = NSTableRowView()
        rowView.selectionHighlightStyle = .regular
        sut.outlineView(outline, didAdd: rowView, forRow: 0)
        XCTAssertEqual(rowView.selectionHighlightStyle, .none)
    }

    func test_selectingRow_tellsDelegateAndColoursOnlyThatRow() {
        let aboutRow = SidebarMenu.allCases.firstIndex(of: .about)!
        outline.selectRowIndexes(IndexSet(integer: aboutRow), byExtendingSelection: false)

        XCTAssertEqual(spy.received, [.about])
        for row in 0 ..< SidebarMenu.allCases.count {
            XCTAssertEqual(rowColour(row), row == aboutRow ? sut.rowBackgroundColor : .clear, "row \(row)")
        }
    }

    func test_selectionDidChange_fromOtherObject_isIgnored() {
        sut.outlineViewSelectionDidChange(selectionNotification("not an outline"))
        XCTAssertTrue(spy.received.isEmpty)
    }

    func test_selectionDidChange_withNothingSelected_doesNotNotify() {
        outline.deselectAll(nil)
        spy.received = []
        sut.outlineViewSelectionDidChange(selectionNotification(outline))
        XCTAssertTrue(spy.received.isEmpty)
        XCTAssertEqual(rowColour(0), sut.rowBackgroundColor, "with no selection the first row is shown as current")
    }

    func test_focusChanges_keepSelectedRowColoured() {
        outline.selectRowIndexes(IndexSet(integer: 2), byExtendingSelection: false)

        sut.windowLostFocus(Notification(name: NSApplication.willResignActiveNotification))
        XCTAssertEqual(rowColour(2), sut.rowBackgroundColor)
        XCTAssertEqual(rowColour(0), .clear)

        sut.windowGainedFocus(Notification(name: NSApplication.willBecomeActiveNotification))
        XCTAssertEqual(rowColour(2), sut.rowBackgroundColor)
        XCTAssertEqual(rowColour(1), .clear)
    }

    func test_setRowColour_withoutRowViews_coloursFirstRowOfSidebar() {
        let empty = NSOutlineView()
        sut.setRowColour(empty, true)
        XCTAssertEqual(outline.rowView(atRow: 0, makeIfNecessary: true)?.backgroundColor, sut.rowBackgroundColor)
    }
}
