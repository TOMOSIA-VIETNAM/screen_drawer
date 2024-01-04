//
//  FontRowView.swift
//  ScreenDrawer
//
//  Created by Mac on 29/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//
import Cocoa

class FontRowView: NSTableRowView {
    static let reuseIdentifier = "FontRowViewReuseIdentifier"
    let fontLabel = NSTextField()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        die()
    }

    override var isSelected: Bool {
        didSet {
            fontLabel.textColor = isSelected ? .systemPurple : .white
        }
    }

    func setupUI() {
        selectionHighlightStyle = .none
        backgroundColor = .clear
        fontLabel.isEditable = false
        fontLabel.isBezeled = false
        fontLabel.isSelectable = false
        fontLabel.drawsBackground = false
        fontLabel.textColor = .white
        addSubview(fontLabel)
        fontLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            fontLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            fontLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
}
