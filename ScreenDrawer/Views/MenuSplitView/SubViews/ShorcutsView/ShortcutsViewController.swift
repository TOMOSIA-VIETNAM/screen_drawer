//
//  ShortcutsViewController.swift
//  ScreenDrawer
//
//  Created by kii on 03/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class ShortcutsViewController: NSViewController {
    @IBOutlet var stackView: NSStackView!
    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        stackView.spacing = 10

        ShortcutsKey.allCases.forEach { item in
            let label = NSTextField(labelWithString: "\(item.title):  \(item.description)")
            label.frame = NSRect(x: 0, y: 0, width: stackView.frame.width, height: 15)
            label.textColor = NSColor.blackText
            label.font = NSFont.systemFont(ofSize: 12)
            stackView.addArrangedSubview(label)
        }

        let assignableLabel = NSTextField(labelWithString: "Assignable Shortcuts (Click on a shortcut to edit or drag it to swap)")
        assignableLabel.frame = NSRect(x: 0, y: 0, width: stackView.frame.width, height: 30)
        assignableLabel.textColor = NSColor.blackText
        assignableLabel.font = NSFont.systemFont(ofSize: 12)
        assignableLabel.lineBreakMode = .byWordWrapping
        assignableLabel.alignment = .center
        stackView.addArrangedSubview(assignableLabel)

        let attributes = [NSAttributedString.Key.foregroundColor: NSColor.blueText]
        let optionTabString = NSMutableAttributedString(string: "(Option-Tab)", attributes: attributes)
        let symbolString = NSMutableAttributedString(string: "Show Without Toolbar:  ⌘⇥ ")
        symbolString.append(optionTabString)
        let showWithoutToolbarLabel = NSTextField(labelWithAttributedString: symbolString)
        showWithoutToolbarLabel.frame = NSRect(x: 0, y: 0, width: stackView.frame.width, height: 30)
        showWithoutToolbarLabel.textColor = NSColor.blackText
        showWithoutToolbarLabel.font = NSFont.systemFont(ofSize: 12)
        showWithoutToolbarLabel.lineBreakMode = .byWordWrapping
        showWithoutToolbarLabel.alignment = .center
        stackView.addArrangedSubview(showWithoutToolbarLabel)
    }
}

enum ShortcutsKey: CaseIterable {
    case shift, command, optionCommand, control, optionControl, option, fn

    var title: String {
        switch self {
        case .shift:
            return "Shift"
        case .command:
            return "Command"
        case .optionCommand:
            return "Option-Command"
        case .control:
            return "Control"
        case .optionControl:
            return "Option-Control"
        case .option:
            return "Option"
        case .fn:
            return "Fn"
        }
    }

    var description: String {
        switch self {
        case .shift:
            return "Flashlight"
        case .command:
            return "Hand Tool"
        case .optionCommand:
            return "Copy Tool"
        case .control:
            return "Scissors Tool"
        case .optionControl:
            return "Earser Tool"
        case .option:
            return "Draw with secondary tool"
        case .fn:
            return "Quick Ghost Mode"
        }
    }
}
