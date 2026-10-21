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

    private var shortcutRecorders: [GlobalShortcuts.Action: ShortcutRecorder] = [:]

    private lazy var restoreShortcutsButton = NSButton(title: Copy("settings.shortcuts.restoreDefaults"), target: self, action: #selector(didClickRestoreShortcuts))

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

        stack.addArrangedSubview(title(Copy("settings.saveFolder")))
        let folderRow = row(saveFolderLabel, changeFolderButton)
        stack.addArrangedSubview(folderRow)
        // Full width, so a long path truncates instead of pushing the button out of the panel
        folderRow.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        stack.setCustomSpacing(24, after: folderRow)

        stack.addArrangedSubview(title(Copy("settings.filenamePrefix")))
        stack.addArrangedSubview(filenamePrefixField)
        filenamePrefixField.widthAnchor.constraint(equalToConstant: 200).isActive = true
        stack.addArrangedSubview(filenameExampleLabel)
        filenameExampleLabel.widthAnchor.constraint(lessThanOrEqualTo: stack.widthAnchor).isActive = true
        stack.setCustomSpacing(24, after: filenameExampleLabel)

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

        stack.addArrangedSubview(title(Copy("settings.defaultTextFont")))
        stack.addArrangedSubview(caption(Copy("settings.defaultTextFont.info")))
        stack.addArrangedSubview(textFontPopUp)
        stack.setCustomSpacing(24, after: textFontPopUp)

        stack.addArrangedSubview(title(Copy("settings.defaultTextSize")))
        stack.addArrangedSubview(caption(Copy("settings.defaultTextSize.info")))
        stack.addArrangedSubview(textSizePopUp)
        stack.setCustomSpacing(24, after: textSizePopUp)

        stack.addArrangedSubview(title(Copy("settings.shortcuts")))
        stack.addArrangedSubview(caption(Copy("settings.shortcuts.info")))
        GlobalShortcuts.Action.allCases.forEach { stack.addArrangedSubview(shortcutRow(for: $0)) }
        stack.addArrangedSubview(restoreShortcutsButton)
        shortcuts.shortcutChanged += weak(Function.updateShortcut)

        let content = (view as! NSBox).contentView!   // loadView made it a box, and a box always has a content view
        content.addSubview(stack)
        NSLayoutConstraint.activate(
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 15),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 15),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -15),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -15)
        )

        updateSaveFolder()
        updateFilenameExample()
        saveFolder.screenshotLocationChangedHandler += weak(Function.updateSaveFolder)

        if let index = Persistence.defaultColorIndex.value, Constants.colors.indices.contains(index) {
            colorsRadioGroup.select(item: index)
        }
        // Subscribing reports the current selection straight away; only later presses are the user's choice
        var isInitialValue = true
        colorsRadioGroup.selectedItem.value(self) { [weak self] color in
            guard !isInitialValue else { isInitialValue = false; return }
            self?.didSelect(color: color)
        }

        textFontPopUp.selectItem(withTitle: Persistence.preferredFontFamily.fontName)
        let size = Persistence.preferredTextSize
        textSizePopUp.selectItem(at: Constants.textSizes.firstIndex(of: size) ?? 0)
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
