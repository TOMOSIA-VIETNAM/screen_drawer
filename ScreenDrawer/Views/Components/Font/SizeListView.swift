//
//  FontTableView.swift
//  ScreenDrawer
//
//  Created by Mac on 29/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa
import Foundation

class SizeListView: NSView, NSTableViewDataSource, NSTableViewDelegate {
    let tableView = NSTableView()
    let scrollView = NSScrollView()
    let sizes = [20, 25, 30, 35, 40, 45, 50, 65, 70, 85, 90, 100]
    let selectedItem: Watchable<Int>
    var onSelected: ((Int) -> Void)?

    override init(frame frameRect: NSRect) {
        selectedItem = .init(sizes[0])
        super.init(frame: frameRect)
        setupTableView()
    }

    required init?(coder: NSCoder) {
        die()
    }

    func setupTableView() {
        wantsLayer = true
        layer?.backgroundColor = Color.recommendBarBackground.cgColor
        layer?.cornerRadius = Constants.toolbarCornerRadius
        scrollView.wantsLayer = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = tableView

        addSubview(scrollView)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.selectionHighlightStyle = .none
        tableView.backgroundColor = Color.recommendBarBackground
        tableView.wantsLayer = true
        tableView.headerView = nil
        tableView.layer?.backgroundColor = Color.recommendBarBackground.cgColor
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scrollView.leftAnchor.constraint(equalTo: leftAnchor),
            scrollView.rightAnchor.constraint(equalTo: rightAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}

extension SizeListView {
    func numberOfRows(in tableView: NSTableView) -> Int {
        return sizes.count
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        return 30
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        return nil
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let identifier = NSUserInterfaceItemIdentifier(rawValue: FontRowView.reuseIdentifier)
        var cell = tableView.makeView(withIdentifier: identifier, owner: self) as? FontRowView
        if cell == nil {
            let newCell = FontRowView()
            newCell.identifier = identifier
            cell = newCell
        }
        let size = sizes[row]
        cell?.isSelected = size == selectedItem.value
        cell?.fontLabel.stringValue = "\(size)"
        return cell
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        selectedItem.value = sizes[row]
        isHidden = true
        return true
    }
}
