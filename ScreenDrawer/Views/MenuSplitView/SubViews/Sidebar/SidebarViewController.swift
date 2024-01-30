//
//  SidebarViewController.swift
//  QuickDraw
//
//  Created by Kii on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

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
                textField.stringValue = menuItem.rawValue
                textField.textColor = .black
            }
            if let imageView = view?.imageView {
                imageView.image = menuItem.icon
            }
        }
        return view
    }
}
