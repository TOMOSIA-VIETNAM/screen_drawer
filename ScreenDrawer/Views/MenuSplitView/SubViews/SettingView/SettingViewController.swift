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
import HotKey

/// Where screenshots are saved and how the user changes it: `Screenshotter.shared` in the app, a fake in tests
protocol SaveFolderProviding: AnyObject {
    var screenshotDirectory: URL? { get }
    var screenshotLocationChangedHandler: Handler<Void> { get }
    @discardableResult func showLocationPicker() -> URL?
}

extension Screenshotter: SaveFolderProviding {}

class SettingViewController: NSViewController, Watcher, NSTextFieldDelegate {
    /// The settings are split into pages, one per sidebar item, so none of them needs to scroll
    enum Page: CaseIterable {
        case general, drawing, effects, shortcuts
    }

    let page: Page

    // Collaborators, replaceable before the view loads so tests never open the folder picker or reach the live canvas
    var saveFolder: SaveFolderProviding = Screenshotter.shared
    var defaultColorChanged: Handler<Int> = NotificationCenter.defaultColorChanged
    var shortcuts: GlobalShortcuts = .shared
    var now: () -> Date = Date.init

    private let saveFolderLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.lineBreakMode = .byTruncatingHead
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()

    private lazy var changeFolderButton = NSButton(title: Copy("settings.saveFolder.change"), target: self, action: #selector(didClickChangeFolder))

    private lazy var filenamePrefixField: NSTextField = {
        let field = NSTextField(string: Persistence.filenamePrefix.value ?? "")
        field.placeholderString = Constants.defaultFilenamePrefix
        field.delegate = self
        field.setAccessibilityLabel(Copy("settings.filenamePrefix"))
        return field
    }()

    private let filenameExampleLabel: NSTextField = {
        let label = NSTextField(labelWithString: "")
        label.font = .systemFont(ofSize: 11)
        label.textColor = .secondaryLabelColor
        label.lineBreakMode = .byTruncatingMiddle
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()

    private let colorsRadioGroup = RadioButtonGroup(options: Constants.colors.map {
        ColorRadioButton(item: $0.color, title: "")
    })

    private lazy var textFontPopUp: NSPopUpButton = {
        let popUp = NSPopUpButton(frame: .zero, pullsDown: false)
        FontFamily.allCases.forEach { family in
            popUp.addItem(withTitle: family.fontName)
            // Each choice previews itself in its own typeface
            popUp.lastItem?.attributedTitle = NSAttributedString(string: family.fontName, attributes: [.font: family.font(size: 14)])
        }
        popUp.target = self
        popUp.action = #selector(didChangeTextFont)
        popUp.setAccessibilityLabel(Copy("settings.defaultTextFont"))
        return popUp
    }()

    private lazy var textSizePopUp: NSPopUpButton = {
        let popUp = NSPopUpButton(frame: .zero, pullsDown: false)
        popUp.addItems(withTitles: Constants.textSizes.map { "\($0)" })
        popUp.target = self
        popUp.action = #selector(didChangeTextSize)
        popUp.setAccessibilityLabel(Copy("settings.defaultTextSize"))
        return popUp
    }()

    private lazy var autoNumberCheckbox: NSButton = {
        let checkbox = NSButton(checkboxWithTitle: Copy("settings.autoNumber.enable"), target: self, action: #selector(didToggleAutoNumber))
        checkbox.state = Persistence.autoNumberSteps.value == true ? .on : .off
        checkbox.setAccessibilityLabel(Copy("settings.autoNumber"))
        return checkbox
    }()

    private lazy var fadeOutCheckbox: NSButton = {
        let checkbox = NSButton(checkboxWithTitle: Copy("settings.fadeOut.enable"), target: self, action: #selector(didToggleFadeOut))
        checkbox.state = Persistence.fadeOutInk.value == true ? .on : .off
        checkbox.setAccessibilityLabel(Copy("settings.fadeOut"))
        return checkbox
    }()

    private lazy var fadeOutSecondsPopUp: NSPopUpButton = {
        let popUp = NSPopUpButton(frame: .zero, pullsDown: false)
        popUp.addItems(withTitles: Constants.fadeOutSeconds.map { "\($0) s" })
        popUp.selectItem(at: Constants.fadeOutSeconds.firstIndex(of: Persistence.preferredFadeOutSeconds) ?? 0)
        popUp.isEnabled = Persistence.fadeOutInk.value == true
        popUp.target = self
        popUp.action = #selector(didChangeFadeOutSeconds)
        popUp.setAccessibilityLabel(Copy("settings.fadeOut.seconds"))
        return popUp
    }()

    private var shortcutRecorders: [GlobalShortcuts.Action: ShortcutRecorder] = [:]

    private lazy var restoreShortcutsButton = NSButton(title: Copy("settings.shortcuts.restoreDefaults"), target: self, action: #selector(didClickRestoreShortcuts))

    init(page: Page) {
        self.page = page
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    override func loadView() {
        view = NSBox.preferencesPanel()
        setup()
    }

    private func setup() {
        let stack: NSStackView = create {
            $0.translatesAutoresizingMaskIntoConstraints = false
            $0.orientation = .vertical
            $0.alignment = .leading
            $0.spacing = 8
        }

        switch page {
        case .general:
            addSaveFolderSection(to: stack)
            addFilenamePrefixSection(to: stack)
        case .drawing:
            addDefaultColorSection(to: stack)
            addDefaultFontSection(to: stack)
            addDefaultTextSizeSection(to: stack)
        case .effects:
            addAutoNumberSection(to: stack)
            addFadeOutSection(to: stack)
        case .shortcuts:
            addShortcutsSection(to: stack)
        }

        // Scrolls rather than squeezing the sections together should a translation or a larger font make a page taller than the panel
        let content = (view as! NSBox).contentView!   // loadView made it a box, and a box always has a content view
        let document = FlippedView()
        document.translatesAutoresizingMaskIntoConstraints = false
        document.addSubview(stack)

        let scrollView = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.documentView = document
        content.addSubview(scrollView)

        NSLayoutConstraint.activate(
            scrollView.topAnchor.constraint(equalTo: content.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            // The document is as wide as the visible area and as tall as its sections
            document.topAnchor.constraint(equalTo: scrollView.contentView.topAnchor),
            document.leadingAnchor.constraint(equalTo: scrollView.contentView.leadingAnchor),
            document.trailingAnchor.constraint(equalTo: scrollView.contentView.trailingAnchor),
            stack.topAnchor.constraint(equalTo: document.topAnchor, constant: 15),
            stack.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 15),
            stack.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -15),
            stack.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -15)
        )

    }

    private func addSaveFolderSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.saveFolder")))
        let folderRow = row(saveFolderLabel, changeFolderButton)
        stack.addArrangedSubview(folderRow)
        // Full width, so a long path truncates instead of pushing the button out of the panel
        folderRow.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        stack.setCustomSpacing(24, after: folderRow)

        updateSaveFolder()
        saveFolder.screenshotLocationChangedHandler += weak(Function.updateSaveFolder)
    }

    private func addFilenamePrefixSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.filenamePrefix")))
        stack.addArrangedSubview(filenamePrefixField)
        filenamePrefixField.widthAnchor.constraint(equalToConstant: 200).isActive = true
        stack.addArrangedSubview(filenameExampleLabel)
        filenameExampleLabel.widthAnchor.constraint(lessThanOrEqualTo: stack.widthAnchor).isActive = true
        stack.setCustomSpacing(24, after: filenameExampleLabel)

        updateFilenameExample()
    }

    private func addDefaultColorSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.defaultColor")))
        stack.addArrangedSubview(caption(Copy("settings.defaultColor.info")))
        colorsRadioGroup.translatesAutoresizingMaskIntoConstraints = false
        colorsRadioGroup.stack.orientation = .horizontal
        colorsRadioGroup.stack.spacing = 12
        zip(colorsRadioGroup.buttons, Constants.colors).forEach { button, color in
            button.toolTip = Copy(color.name)
            button.setAccessibilityLabel(Copy(color.name))
        }
        stack.addArrangedSubview(colorsRadioGroup)
        stack.setCustomSpacing(24, after: colorsRadioGroup)

        if let index = Persistence.defaultColorIndex.value, Constants.colors.indices.contains(index) {
            colorsRadioGroup.select(item: index)
        }
        // Subscribing reports the current selection straight away; only later presses are the user's choice
        var isInitialValue = true
        colorsRadioGroup.selectedItem.value(self) { [weak self] color in
            guard !isInitialValue else { isInitialValue = false; return }
            self?.didSelect(color: color)
        }
    }

    private func addDefaultFontSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.defaultTextFont")))
        stack.addArrangedSubview(caption(Copy("settings.defaultTextFont.info")))
        stack.addArrangedSubview(textFontPopUp)
        stack.setCustomSpacing(24, after: textFontPopUp)

        textFontPopUp.selectItem(withTitle: Persistence.preferredFontFamily.fontName)
    }

    private func addDefaultTextSizeSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.defaultTextSize")))
        stack.addArrangedSubview(caption(Copy("settings.defaultTextSize.info")))
        stack.addArrangedSubview(textSizePopUp)
        stack.setCustomSpacing(24, after: textSizePopUp)

        textSizePopUp.selectItem(at: Constants.textSizes.firstIndex(of: Persistence.preferredTextSize) ?? 0)
    }

    private func addAutoNumberSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.autoNumber")))
        stack.addArrangedSubview(caption(Copy("settings.autoNumber.info")))
        stack.addArrangedSubview(autoNumberCheckbox)
        stack.setCustomSpacing(24, after: autoNumberCheckbox)
    }

    private func addFadeOutSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.fadeOut")))
        stack.addArrangedSubview(caption(Copy("settings.fadeOut.info")))
        stack.addArrangedSubview(fadeOutCheckbox)
        stack.addArrangedSubview(fadeOutSecondsPopUp)
        stack.setCustomSpacing(24, after: fadeOutSecondsPopUp)
    }

    private func addShortcutsSection(to stack: NSStackView) {
        stack.addArrangedSubview(title(Copy("settings.shortcuts")))
        stack.addArrangedSubview(caption(Copy("settings.shortcuts.info")))
        GlobalShortcuts.Action.allCases.forEach { stack.addArrangedSubview(shortcutRow(for: $0)) }
        stack.addArrangedSubview(restoreShortcutsButton)
        shortcuts.shortcutChanged += weak(Function.updateShortcut)
    }

    private func title(_ string: String) -> NSTextField {
        let label = NSTextField(labelWithString: string)
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = .labelColor
        return label
    }

    private func caption(_ string: String) -> NSTextField {
        let label = NSTextField(labelWithString: string)
        label.font = .systemFont(ofSize: 11)
        label.textColor = .secondaryLabelColor
        return label
    }

    private func row(_ views: NSView...) -> NSStackView {
        let row = NSStackView(views: views)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 10
        row.translatesAutoresizingMaskIntoConstraints = false
        return row
    }

    private func shortcutRow(for action: GlobalShortcuts.Action) -> NSStackView {
        let name: String
        switch action {
        case .toggleApp: name = Copy("settings.shortcuts.toggleApp")
        case .record: name = Copy("settings.shortcuts.record")
        case .passThrough: name = Copy("settings.shortcuts.passThrough")
        }

        let label = NSTextField(labelWithString: name)
        label.widthAnchor.constraint(equalToConstant: 180).isActive = true

        let recorder = ShortcutRecorder(keyCombo: shortcuts.keyCombo(for: action))
        recorder.setAccessibilityLabel(name)
        recorder.recorded.value(self) { [weak self] keyCombo in self?.didRecord(keyCombo, for: action) }
        // The hotkeys would otherwise catch the very combination being typed
        recorder.recordingChanged.value(self) { [weak self] isRecording in self?.shortcuts.isPaused = isRecording }
        shortcutRecorders[action] = recorder

        return row(label, recorder)
    }

    private func didRecord(_ keyCombo: KeyCombo, for action: GlobalShortcuts.Action) {
        // Refused when another shortcut already uses it; on success `updateShortcut` shows the new one
        if !shortcuts.setKeyCombo(keyCombo, for: action) {
            NSSound.beep()
        }
    }

    private func updateShortcut(_ action: GlobalShortcuts.Action) {
        shortcutRecorders[action]?.keyCombo = shortcuts.keyCombo(for: action)
    }

    private func updateSaveFolder() {
        let path = saveFolder.screenshotDirectory?.pathByAddingTildeIfPossible
        saveFolderLabel.stringValue = path ?? Copy("settings.saveFolder.none")
        saveFolderLabel.textColor = path == nil ? .secondaryLabelColor : .labelColor
        saveFolderLabel.toolTip = path
    }

    private func updateFilenameExample() {
        let example = "\(Persistence.preferredFilenamePrefix) \(now().as(.screenshot)).png"
        filenameExampleLabel.stringValue = Copy("settings.filenamePrefix.example", example)
    }

    func controlTextDidChange(_ notification: Notification) {
        Persistence.filenamePrefix.value = filenamePrefixField.stringValue
        updateFilenameExample()
    }

    private func didSelect(color: NSColor) {
        guard let index = Constants.colors.firstIndex(where: { $0.color == color }) else { return }
        Persistence.defaultColorIndex.value = index
        defaultColorChanged.send(index)
    }

    @objc private func didClickChangeFolder() {
        // The picker reports the new folder through `screenshotLocationChangedHandler`
        saveFolder.showLocationPicker()
    }

    @objc private func didClickRestoreShortcuts() {
        shortcuts.restoreDefaults()
    }

    @objc private func didChangeTextFont() {
        Persistence.defaultTextFont.value = FontFamily.allCases[textFontPopUp.indexOfSelectedItem].fontFamily
    }

    @objc private func didToggleAutoNumber() {
        Persistence.autoNumberSteps.value = autoNumberCheckbox.state == .on
    }

    @objc private func didToggleFadeOut() {
        let isOn = fadeOutCheckbox.state == .on
        Persistence.fadeOutInk.value = isOn
        fadeOutSecondsPopUp.isEnabled = isOn
    }

    @objc private func didChangeFadeOutSeconds() {
        Persistence.fadeOutSeconds.value = Constants.fadeOutSeconds[fadeOutSecondsPopUp.indexOfSelectedItem]
    }

    @objc private func didChangeTextSize() {
        Persistence.defaultTextSize.value = Constants.textSizes[textSizePopUp.indexOfSelectedItem]
    }
}

extension NSBox {
    /// Background shared by the panes shown next to the Preferences sidebar
    static func preferencesPanel() -> NSBox {
        let box = NSBox()
        box.boxType = .custom
        box.borderColor = .gridColor
        box.fillColor = NSColor(red: 0.957, green: 0.937, blue: 0.949, alpha: 1)
        // The panel keeps its light fill in Dark Mode too, so its text and controls must stay light-styled
        box.appearance = NSAppearance(named: .aqua)
        return box
    }
}

/// Lays out from the top-left, as the content of a scroll view should
private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
