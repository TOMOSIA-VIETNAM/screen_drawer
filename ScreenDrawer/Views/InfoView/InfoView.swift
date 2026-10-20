//
//  InfoView.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 30/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class InfoView: NSVisualEffectView, Watcher {
    enum Links: URL {
        typealias RawValue = URL
        case saveLocation = "qd://saveLocation"
        case github = "qd://github"
    }

    /// Fires when the user clicks the close button
    let closeRequested: Handler<Void> = .init()

    private lazy var closeButton: NSButton = {
        let button = NSButton(image: Self.closeImage, target: self, action: #selector(onClickClose))
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isBordered = false
        button.imageScaling = .scaleProportionallyUpOrDown
        button.contentTintColor = .lightText
        button.toolTip = Copy("info.close")
        button.setAccessibilityLabel(Copy("info.close"))
        return button
    }()

    private static var closeImage: NSImage { closeImage(systemSymbolName: "xmark.circle.fill") }

    /// The SF Symbol on macOS 11+, else (older macOS or unknown symbol) the classic stop icon
    static func closeImage(systemSymbolName: String) -> NSImage {
        if #available(macOS 11.0, *), let image = NSImage(systemSymbolName: systemSymbolName, accessibilityDescription: Copy("info.close")) {
            return image
        }
        return NSImage(named: NSImage.stopProgressFreestandingTemplateName)!
    }

    private var screenshotLabel: LinkyTextView?
    private var recordingLabel: LinkyTextView?

    private let mainStack: NSStackView = create {
        $0.spacing = 10
        $0.orientation = .vertical
    }

    private let saveFolder: SaveFolderProviding

    convenience init() {
        self.init(saveFolder: Screenshotter.shared)
    }

    init(saveFolder: SaveFolderProviding) {
        self.saveFolder = saveFolder
        super.init(frame: .zero)
        setup()
    }

    required init?(coder decoder: NSCoder) {
        saveFolder = Screenshotter.shared
        super.init(coder: decoder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.cornerRadius = 20
        if #available(macOS 10.14, *) {
            appearance = .init(named: .darkAqua)
            material = .hudWindow
        }

        blendingMode = .behindWindow

        addText()
        addSubview(closeButton)

        NSLayoutConstraint.activate(
            widthAnchor.constraint(equalToConstant: 500),
            closeButton.topAnchor.constraint(equalTo: topAnchor, constant: 14),
            closeButton.rightAnchor.constraint(equalTo: rightAnchor, constant: -14),
            closeButton.widthAnchor.constraint(equalToConstant: 20),
            closeButton.heightAnchor.constraint(equalToConstant: 20)
        )
    }

    @objc private func onClickClose() {
        closeRequested.send(())
    }

    // Swallow clicks on the panel so they don't fall through and start a drawing on the canvas underneath
    override func mouseDown(with event: NSEvent) {}
    override func mouseDragged(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {}

    private func addText() {
        add(centered: Text(copy: "info.title").font(.title).color(.lightText), customSpace: 30)
        add(shortcutStyle(Copy("info.shortcut.numbers")), descriptionStyle(Copy("info.shortcut.numbers.info")))
        add(shortcutStyle(Copy("info.shortcut.letters")), descriptionStyle(Copy("info.shortcut.letters.info")))
        add(shortcutStyle(Copy("info.shortcut.backspace")), descriptionStyle(Copy("info.shortcut.backspace.info")))
        add(shortcutStyle(Copy("info.shortcut.slash")), descriptionStyle(Copy("info.shortcut.slash.info")))
        add(shortcutStyle(Copy("info.shortcut.opt_slash")), descriptionStyle(Copy("info.shortcut.opt_slash.info")))
        add(shortcutStyle(Copy("info.shortcut.hide")), descriptionStyle(Copy("info.shortcut.hide.info")))
        recordingLabel = add(shortcutStyle(Copy("info.shortcut.recording")), recordingDescription()).1
        add(shortcutStyle(Copy("info.shortcut.quit")), descriptionStyle(Copy("info.shortcut.quit.info")))
        add(shortcutStyle(Copy("info.shortcut.screenshot.clipboard")), descriptionStyle(Copy("info.shortcut.screenshot.clipboard.info")))
        screenshotLabel = add(shortcutStyle(Copy("info.shortcut.screenshot")), screenshotDescription()).1


        add(shortcutStyle(Copy("info.shortcut.esc")), descriptionStyle(Copy("info.shortcut.esc.info")), customSpace: 30)

        saveFolder.screenshotLocationChangedHandler += weak(Function.updateSaveLocationDescriptions)

        addSubview(mainStack)
        NSLayoutConstraint.activate(
            mainStack.constraintsFillingSuperview(insets: .allEdges(20))
        )
    }

    private func updateSaveLocationDescriptions() {
        screenshotLabel?.textStorage?.setAttributedString(screenshotDescription().attributedString)
        recordingLabel?.textStorage?.setAttributedString(recordingDescription().attributedString)
        screenshotLabel?.invalidateIntrinsicContentSize()
        recordingLabel?.invalidateIntrinsicContentSize()
    }

    private func screenshotDescription() -> AttributedStringGenerator {
        let screenshotLocation = saveFolder.screenshotDirectory?.pathByAddingTildeIfPossible ?? Copy("info.shortcut.screenshot.info.select")
        let screenshotDescriptionPrefix = descriptionStyle(Copy("info.shortcut.screenshot.info", screenshotLocation))
        let finalString = screenshotDescriptionPrefix + linkStyle(screenshotLocation, Links.saveLocation.rawValue)
        Log("Screenshot URL updated:", finalString.attributedString.string)
        return finalString
    }

    private func recordingDescription() -> AttributedStringGenerator {
        let screenshotLocation = saveFolder.screenshotDirectory?.pathByAddingTildeIfPossible ?? Copy("info.shortcut.screenshot.info.select")
        let screenshotDescriptionPrefix = descriptionStyle(Copy("info.shortcut.recording.info", screenshotLocation))
        let finalString = screenshotDescriptionPrefix + linkStyle(screenshotLocation, Links.saveLocation.rawValue)
        return finalString
    }

    private func add(centered text: AttributedStringGenerator, customSpace: CGFloat? = nil) {
        let label = LinkyTextView(label: text)
        label.linkHandler += weak(Function.handle(link:))
        label.alignment = .center
        mainStack.addArrangedSubview(label)

        // A little hack because LinkyTextView needs to calculate it's own content size
        label.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        if let space = customSpace {
            mainStack.setCustomSpacing(space, after: label)
        }
    }

    @discardableResult
    private func add(_ shortcut: AttributedStringGenerator, _ info: AttributedStringGenerator, customSpace: CGFloat? = nil) -> (NSTextField, LinkyTextView) {
        let stack: NSStackView = create {
            $0.spacing = 0
            $0.alignment = .top
            $0.distribution = .fill
        }

        let shortcutLabel = NSTextField(label: shortcut)
        stack.addArrangedSubview(shortcutLabel)
        shortcutLabel.widthAnchor.constraint(equalToConstant: 70).isActive = true

        let infoLabel = LinkyTextView(label: info)
        infoLabel.linkHandler += weak(Function.handle(link:))
        stack.addArrangedSubview(infoLabel)
        infoLabel.widthAnchor.constraint(equalToConstant: 320).isActive = true

        mainStack.addArrangedSubview(stack)

        if let space = customSpace {
            mainStack.setCustomSpacing(space, after: stack)
        }

        return (shortcutLabel, infoLabel)
    }

    private func shortcutStyle(_ string: String) -> Text {
        Text(string).font(.light).color(.lightText)
    }

    private func descriptionStyle(_ string: String) -> Text {
        Text(string).font(.regular).color(.lightText)
    }

    private func linkStyle(_ string: String, _ link: URL) -> Text {
        Text(string).font(.regular).color(.lightText).link(link)
    }

    private func handle(link: URL) {
        guard let linkType = Links(rawValue: link) else { return }

        switch linkType {
        case .saveLocation: saveFolder.showLocationPicker()
        case .github: return
        }
    }
}
