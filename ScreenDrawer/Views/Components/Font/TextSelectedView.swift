//
//  TextSelectView.swift
//  ScreenDrawer
//
//  Created by Mac on 28/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa

class TextSelectedView: NSView {
    private var stackView: NSStackView = create {
        $0.orientation = .horizontal
        $0.distribution = .fill
        $0.spacing = 10
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var contentText: NSTextField = create {
        $0.cell = CustomTextFieldCell()
        $0.backgroundColor = .clear
        $0.isEditable = false
        $0.isBezeled = false
        $0.textColor = .white
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var imageView: NSImageView = create {
        $0.image = NSImage(named: "iconSelected")
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var button: NSButton = create {
        $0.title = ""
        $0.isTransparent = true
        $0.layer?.backgroundColor = .clear
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var font: NSFont = .systemFont(ofSize: 14) {
        didSet {
            contentText.cell?.font = font
        }
    }

    var text: String = "" {
        didSet {
            contentText.cell?.title = text
        }
    }

    init() {
        super.init(frame: .zero)
        reloadStyle()
    }

    required init?(coder: NSCoder) { die() }

    func reloadStyle() {
        wantsLayer = true
        layer?.backgroundColor = Color.recommendBarBackground.cgColor
        layer?.cornerRadius = 5
        layer?.masksToBounds = true
        addSubview(stackView)
        stackView.addArrangedSubview(contentText)
        stackView.addArrangedSubview(imageView)
        addSubview(button)

        NSLayoutConstraint.activate(
            contentText.topAnchor.constraint(equalTo: stackView.topAnchor),
            contentText.bottomAnchor.constraint(equalTo: stackView.bottomAnchor),
            imageView.widthAnchor.constraint(equalToConstant: 30),
            button.topAnchor.constraint(equalTo: topAnchor),
            button.leftAnchor.constraint(equalTo: leftAnchor),
            button.bottomAnchor.constraint(equalTo: bottomAnchor),
            button.rightAnchor.constraint(equalTo: rightAnchor),

            stackView.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            stackView.leftAnchor.constraint(equalTo: leftAnchor, constant: 5),
            stackView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5),
            stackView.rightAnchor.constraint(equalTo: rightAnchor, constant: -5)
        )
    }
}
