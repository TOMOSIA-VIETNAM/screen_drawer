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

class AboutViewController: NSViewController {
    /// The bundle's Info.plist; replaceable before the view loads so tests can check the fallbacks
    var infoDictionary: [String: Any]? = Bundle.main.infoDictionary

    override func loadView() {
        view = NSBox.preferencesPanel()
        setup()
    }

    private func setup() {
        let info = infoDictionary ?? [:]
        let name = info["CFBundleName"] as? String ?? "Screen Draw"
        let version = info["CFBundleShortVersionString"] as? String ?? ""
        let build = info["CFBundleVersion"] as? String ?? ""

        let iconView = NSImageView(image: NSApp.applicationIconImage)
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyUpOrDown

        let appStack = stack(
            label(name, font: .systemFont(ofSize: 20, weight: .bold)),
            label(Copy("about.version", version, build), font: .systemFont(ofSize: 12), color: .secondaryLabelColor)
        )
        appStack.spacing = 4

        // App name and version on the left, its icon on the right
        let header = NSStackView(views: [appStack, iconView])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.distribution = .equalSpacing
        header.translatesAutoresizingMaskIntoConstraints = false

        let description = label(Copy("about.description"), font: .systemFont(ofSize: 12))
        description.lineBreakMode = .byWordWrapping
        description.maximumNumberOfLines = 0
        description.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false

        let content = stack(
            header,
            description,
            separator,
            label(info["NSHumanReadableCopyright"] as? String ?? "", font: .systemFont(ofSize: 11), color: .secondaryLabelColor)
        )
        content.spacing = 8
        content.setCustomSpacing(16, after: header)
        content.setCustomSpacing(16, after: description)
        content.setCustomSpacing(16, after: separator)

        let container = (view as! NSBox).contentView!   // loadView made it a box, and a box always has a content view
        container.addSubview(content)
        NSLayoutConstraint.activate(
            content.topAnchor.constraint(equalTo: container.topAnchor, constant: 15),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 15),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -15),
            content.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -15),
            header.widthAnchor.constraint(equalTo: content.widthAnchor),
            description.widthAnchor.constraint(equalTo: content.widthAnchor),
            separator.widthAnchor.constraint(equalTo: content.widthAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 72),
            iconView.heightAnchor.constraint(equalToConstant: 72)
        )
    }

    private func stack(_ views: NSView...) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }

    private func label(_ string: String, font: NSFont, color: NSColor = .labelColor) -> NSTextField {
        let label = NSTextField(labelWithString: string)
        label.font = font
        label.textColor = color
        return label
    }
}
