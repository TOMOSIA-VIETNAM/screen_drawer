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

protocol SidebarViewControllerDelegate: AnyObject {
    func onChangeSidebar(_ value: SidebarMenu)
}

class SidebarViewController: NSViewController {
    @IBOutlet var sidebar: NSOutlineView!
    var rowBackgroundColor: NSColor = .lightGray
    weak var delegate: SidebarViewControllerDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        // Setup notification for window losing and gaining focus
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowLostFocus),
            name: NSApplication.willResignActiveNotification,
            object: nil)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowGainedFocus),
            name: NSApplication.willBecomeActiveNotification,
            object: nil)
    }
}

extension SidebarViewController: NSOutlineViewDataSource {
    // Number of items in the sidebar
    func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
        return SidebarMenu.allCases.count
    }

    // Items to be added to sidebar
    func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
        return SidebarMenu.allCases[index]
    }

    // Whether rows are expandable by an arrow
    func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
        return false
    }

    // Height of each row
    func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> CGFloat {
        return 22
    }

    @objc func windowLostFocus(_ notification: Notification) {
        setRowColour(sidebar, false)
    }

    @objc func windowGainedFocus(_ notification: Notification) {
        setRowColour(sidebar, true)
    }

    // When a row is selected
    func outlineViewSelectionDidChange(_ notification: Notification) {
        guard let outlineView = notification.object as? NSOutlineView else { return }
        setRowColour(outlineView, true)
        if let item = outlineView.item(atRow: outlineView.selectedRow) as? SidebarMenu {
            delegate?.onChangeSidebar(item)
        }
    }

    func setRowColour(_ outlineView: NSOutlineView, _ windowFocused: Bool) {
        let rows = IndexSet(integersIn: 0 ..< outlineView.numberOfRows)
        let rowViews = rows.compactMap { outlineView.rowView(atRow: $0, makeIfNecessary: false) }
        var initialLoad = true
        // Iterate over each row in the outlineView
        for rowView in rowViews {
            if rowView.isSelected { initialLoad = false }
            if windowFocused && rowView.isSelected {
                rowView.backgroundColor = rowBackgroundColor
            } else if rowView.isSelected {
                rowView.backgroundColor = rowBackgroundColor
            } else {
                rowView.backgroundColor = .clear
            }
        }
        if initialLoad { setInitialRowColour() }
    }

    // Set row color on init
    func setInitialRowColour() {
        sidebar.rowView(atRow: 0, makeIfNecessary: true)?.backgroundColor = rowBackgroundColor
    }

    // Remove default selection colour
    func outlineView(_ outlineView: NSOutlineView, didAdd rowView: NSTableRowView, forRow row: Int) {
        rowView.selectionHighlightStyle = .none
    }
}

extension SidebarViewController: NSOutlineViewDelegate {
    // Populate outlineView
    func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
        var view: NSTableCellView?
        if let menuItem = item as? SidebarMenu {
            view = outlineView.makeView(withIdentifier: NSUserInterfaceItemIdentifier(rawValue: "ItemCell"), owner: self) as? NSTableCellView
            if let textField = view?.textField {
                textField.stringValue = menuItem.title
                textField.textColor = .black
            }
            if let imageView = view?.imageView {
                imageView.image = menuItem.icon
            }
        }
        return view
    }
}
