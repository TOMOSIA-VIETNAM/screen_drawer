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

import HotKey
import XCTest
@testable import Screen_Draw

final class SettingViewControllerTests: XCTestCase {
    private var sandbox: PersistenceSandbox!
    private var saveFolder: FFakeSaveFolder!
    private var colorChanged: Handler<Int>!
    private var sentColors: [Int] = []
    private var shortcutsFixture: GShortcutsFixture!
    private let fixedDate = Date(timeIntervalSince1970: 1_700_000_000)

    override func setUp() {
        super.setUp()
        sandbox = PersistenceSandbox(keys: ["qd.filenamePrefix", "qd.defaultColorIndex", "qd.defaultTextFont", "qd.defaultTextSize", "qd.autoNumberSteps", "qd.fadeOutInk", "qd.fadeOutSeconds"])
        saveFolder = FFakeSaveFolder()
        colorChanged = Handler<Int>()
        sentColors = []
        shortcutsFixture = GShortcutsFixture()
        colorChanged.value(self) { [weak self] in self?.sentColors.append($0) }
    }

    override func tearDown() {
        sandbox.restore()
        sandbox = nil
        shortcutsFixture.restore()
        shortcutsFixture = nil
        saveFolder = nil
        colorChanged = nil
        super.tearDown()
    }

    private func makeLoaded(_ page: SettingViewController.Page = .general) -> SettingViewController {
        let controller = SettingViewController(page: page)
        controller.saveFolder = saveFolder
        controller.defaultColorChanged = colorChanged
        controller.shortcuts = shortcutsFixture.shortcuts
        let date = fixedDate
        controller.now = { date }
        _ = controller.view
        return controller
    }

    // MARK: - Finding controls

    private func textFields(_ controller: SettingViewController) -> [NSTextField] {
        fDescendants(of: controller.view, NSTextField.self)
    }

    private func folderLabel(_ controller: SettingViewController) throws -> NSTextField {
        try XCTUnwrap(textFields(controller).first { $0.lineBreakMode == .byTruncatingHead })
    }

    private func prefixField(_ controller: SettingViewController) throws -> NSTextField {
        try XCTUnwrap(textFields(controller).first { $0.placeholderString == Constants.defaultFilenamePrefix })
    }

    private func exampleLabel(_ controller: SettingViewController) throws -> NSTextField {
        try XCTUnwrap(textFields(controller).first { $0.lineBreakMode == .byTruncatingMiddle })
    }

    private func colorGroup(_ controller: SettingViewController) throws -> RadioButtonGroup<NSColor, ColorRadioButton> {
        try XCTUnwrap(fDescendants(of: controller.view, RadioButtonGroup<NSColor, ColorRadioButton>.self).first)
    }

    private func popUp(_ controller: SettingViewController, itemCount: Int) throws -> NSPopUpButton {
        try XCTUnwrap(fDescendants(of: controller.view, NSPopUpButton.self).first { $0.numberOfItems == itemCount })
    }

    private func fontPopUp(_ controller: SettingViewController) throws -> NSPopUpButton {
        try popUp(controller, itemCount: FontFamily.allCases.count)
    }

    private func sizePopUp(_ controller: SettingViewController) throws -> NSPopUpButton {
        try popUp(controller, itemCount: Constants.textSizes.count)
    }

    private func trigger(_ control: NSControl) throws {
        XCTAssertTrue(NSApp.sendAction(try XCTUnwrap(control.action), to: control.target, from: control))
    }

    private func expectedExample(prefix: String) -> String {
        Copy("settings.filenamePrefix.example", "\(prefix) \(fixedDate.as(.screenshot)).png")
    }

    // MARK: - Defaults

    func test_collaborators_defaultToLiveApp() {
        let controller = SettingViewController(page: .general)
        XCTAssertTrue(controller.saveFolder === Screenshotter.shared)
        XCTAssertTrue(controller.defaultColorChanged === NotificationCenter.defaultColorChanged)
        XCTAssertTrue(controller.shortcuts === GlobalShortcuts.shared)
        XCTAssertLessThan(abs(controller.now().timeIntervalSinceNow), 5)
    }

    /// The text each page shows, by page
    private let pageStrings: [SettingViewController.Page: [String]] = [
        .general: ["settings.saveFolder", "settings.filenamePrefix"],
        .drawing: ["settings.defaultColor", "settings.defaultColor.info", "settings.defaultTextFont", "settings.defaultTextFont.info",
                   "settings.defaultTextSize", "settings.defaultTextSize.info"],
        .effects: ["settings.autoNumber", "settings.autoNumber.info", "settings.fadeOut", "settings.fadeOut.info"],
        .shortcuts: ["settings.shortcuts", "settings.shortcuts.info", "settings.shortcuts.toggleApp", "settings.shortcuts.record"],
    ]

    func test_loadView_isPreferencesPanel() {
        let box = makeLoaded().view as? NSBox
        XCTAssertEqual(box?.boxType, .custom)
        XCTAssertEqual(box?.appearance?.name, .aqua)
        XCTAssertEqual(box?.borderColor, .gridColor)
    }

    func test_eachPage_showsItsOwnSectionsOnly() {
        for page in SettingViewController.Page.allCases {
            let strings = textFields(makeLoaded(page)).map { $0.stringValue }
            for (other, keys) in pageStrings {
                keys.forEach { XCTAssertEqual(strings.contains(Copy($0)), other == page, "\($0) on \(page)") }
            }
        }
    }

    func test_pages_fitThePanelWithoutScrolling() throws {
        for page in SettingViewController.Page.allCases {
            let controller = makeLoaded(page)
            let scrollView = try XCTUnwrap(fDescendants(of: controller.view, NSScrollView.self).first)
            // The size the sidebar's content pane gives a page
            controller.view.setFrameSize(NSSize(width: 350, height: 560))
            controller.view.layoutSubtreeIfNeeded()

            let document = try XCTUnwrap(scrollView.documentView)
            XCTAssertLessThanOrEqual(document.frame.height, 560, "\(page)")
            XCTAssertEqual(document.frame.width, scrollView.contentView.frame.width, accuracy: 0.5, "\(page)")
            withExtendedLifetime(controller) {}
        }
    }

    // MARK: - Save folder

    func test_saveFolder_none_showsPlaceholderInSecondaryColour() throws {
        let label = try folderLabel(makeLoaded())
        XCTAssertEqual(label.stringValue, Copy("settings.saveFolder.none"))
        XCTAssertEqual(label.textColor, .secondaryLabelColor)
        XCTAssertNil(label.toolTip)
    }

    func test_saveFolder_chosen_showsAbbreviatedPath() throws {
        let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Pictures")
        saveFolder.screenshotDirectory = folder
        let label = try folderLabel(makeLoaded())
        XCTAssertEqual(label.stringValue, folder.pathByAddingTildeIfPossible)
        XCTAssertTrue(label.stringValue.hasPrefix("~"))
        XCTAssertEqual(label.textColor, .labelColor)
        XCTAssertEqual(label.toolTip, folder.pathByAddingTildeIfPossible)
    }

    func test_saveFolder_changed_updatesLabel() throws {
        let controller = makeLoaded()
        let folder = FileManager.default.temporaryDirectory
        saveFolder.screenshotDirectory = folder

        saveFolder.screenshotLocationChangedHandler.send()

        XCTAssertEqual(try folderLabel(controller).stringValue, folder.pathByAddingTildeIfPossible)
    }

    func test_changeFolderButton_opensPicker() throws {
        let controller = makeLoaded()
        let button = try XCTUnwrap(fDescendants(of: controller.view, NSButton.self).first { $0.title == Copy("settings.saveFolder.change") })
        try trigger(button)
        XCTAssertEqual(saveFolder.pickerCalls, 1)
    }

    // MARK: - File name prefix

    func test_filenamePrefix_unset_showsEmptyFieldAndDefaultExample() throws {
        let controller = makeLoaded()
        XCTAssertEqual(try prefixField(controller).stringValue, "")
        XCTAssertEqual(try exampleLabel(controller).stringValue, expectedExample(prefix: Constants.defaultFilenamePrefix))
    }

    func test_filenamePrefix_stored_isShownInFieldAndExample() throws {
        Persistence.filenamePrefix.value = "Bug"
        let controller = makeLoaded()
        XCTAssertEqual(try prefixField(controller).stringValue, "Bug")
        XCTAssertEqual(try exampleLabel(controller).stringValue, expectedExample(prefix: "Bug"))
    }

    func test_typingPrefix_savesItAndUpdatesExample() throws {
        let controller = makeLoaded()
        let field = try prefixField(controller)
        XCTAssertTrue(field.delegate === controller)

        field.stringValue = "Report"
        controller.controlTextDidChange(Notification(name: NSControl.textDidChangeNotification, object: field))

        XCTAssertEqual(Persistence.filenamePrefix.value, "Report")
        XCTAssertEqual(try exampleLabel(controller).stringValue, expectedExample(prefix: "Report"))
    }

    // MARK: - Default colour

    func test_defaultColor_unset_selectsNothingAndSendsNothing() throws {
        let group = try colorGroup(makeLoaded(.drawing))
        XCTAssertTrue(group.buttons.allSatisfy { $0.radioState == .normal })
        XCTAssertTrue(sentColors.isEmpty)
    }

    func test_defaultColor_stored_isSelectedWithoutBeingResent() throws {
        Persistence.defaultColorIndex.value = 2
        let group = try colorGroup(makeLoaded(.drawing))
        XCTAssertEqual(group.buttons[2].radioState, .selected)
        XCTAssertEqual(group.selectedItem.value, Constants.colors[2].color)
        XCTAssertTrue(sentColors.isEmpty)
    }

    func test_defaultColor_storedOutOfRange_isIgnored() throws {
        Persistence.defaultColorIndex.value = Constants.colors.count
        let group = try colorGroup(makeLoaded(.drawing))
        XCTAssertTrue(group.buttons.allSatisfy { $0.radioState == .normal })
    }

    func test_colorButtons_areLabelledWithColourNames() throws {
        let group = try colorGroup(makeLoaded(.drawing))
        XCTAssertEqual(group.buttons.count, Constants.colors.count)
        zip(group.buttons, Constants.colors).forEach { button, color in
            XCTAssertEqual(button.toolTip, Copy(color.name))
            XCTAssertEqual(button.accessibilityLabel(), Copy(color.name))
        }
    }

    func test_pickingColor_savesAndAnnouncesIt() throws {
        let controller = makeLoaded(.drawing)
        let group = try colorGroup(controller)
        group.select(item: 3)
        XCTAssertEqual(Persistence.defaultColorIndex.value, 3)
        XCTAssertEqual(sentColors, [3])
        withExtendedLifetime(controller) {}
    }

    func test_unknownColor_isIgnored() throws {
        let group = try colorGroup(makeLoaded(.drawing))
        group.selectedItem.value = NSColor(red: 0.123, green: 0.456, blue: 0.789, alpha: 1)
        XCTAssertNil(Persistence.defaultColorIndex.value)
        XCTAssertTrue(sentColors.isEmpty)
    }

    // MARK: - Default text font and size

    func test_fontPopUp_listsFamiliesAndSelectsPreferred() throws {
        Persistence.defaultTextFont.value = FontFamily.lato.fontFamily
        let popUp = try fontPopUp(makeLoaded(.drawing))
        XCTAssertEqual(popUp.itemTitles, FontFamily.allCases.map { $0.fontName })
        XCTAssertEqual(popUp.indexOfSelectedItem, FontFamily.allCases.firstIndex(of: .lato))
        XCTAssertEqual(popUp.accessibilityLabel(), Copy("settings.defaultTextFont"))
    }

    func test_fontPopUp_unset_selectsDefaultFamily() throws {
        let popUp = try fontPopUp(makeLoaded(.drawing))
        XCTAssertEqual(popUp.indexOfSelectedItem, FontFamily.allCases.firstIndex(of: Constants.defaultFontFamily))
    }

    func test_choosingFont_savesFamily() throws {
        let controller = makeLoaded(.drawing)
        let popUp = try fontPopUp(controller)
        popUp.selectItem(at: 0)
        try trigger(popUp)
        XCTAssertEqual(Persistence.defaultTextFont.value, FontFamily.allCases[0].fontFamily)
        withExtendedLifetime(controller) {}
    }

    func test_sizePopUp_selectsStoredSize() throws {
        Persistence.defaultTextSize.value = 50
        let popUp = try sizePopUp(makeLoaded(.drawing))
        XCTAssertEqual(popUp.itemTitles, Constants.textSizes.map { "\($0)" })
        XCTAssertEqual(popUp.indexOfSelectedItem, Constants.textSizes.firstIndex(of: 50))
    }

    func test_sizePopUp_sizeNotInList_selectsFirst() throws {
        Persistence.defaultTextSize.value = 33
        XCTAssertEqual(try sizePopUp(makeLoaded(.drawing)).indexOfSelectedItem, 0)
    }

    func test_autoNumber_unset_isOff() throws {
        let controller = makeLoaded(.effects)
        let checkbox = try XCTUnwrap(fDescendants(of: controller.view, NSButton.self).first { $0.title == Copy("settings.autoNumber.enable") })
        XCTAssertEqual(checkbox.state, .off)
        withExtendedLifetime(controller) {}
    }

    func test_autoNumber_stored_isShownAndToggleSaves() throws {
        Persistence.autoNumberSteps.value = true
        let controller = makeLoaded(.effects)
        let checkbox = try XCTUnwrap(fDescendants(of: controller.view, NSButton.self).first { $0.title == Copy("settings.autoNumber.enable") })
        XCTAssertEqual(checkbox.state, .on)

        checkbox.state = .off
        try trigger(checkbox)
        XCTAssertEqual(Persistence.autoNumberSteps.value, false)

        checkbox.state = .on
        try trigger(checkbox)
        XCTAssertEqual(Persistence.autoNumberSteps.value, true)
        withExtendedLifetime(controller) {}
    }

    private func fadeOutControls(_ controller: SettingViewController) throws -> (NSButton, NSPopUpButton) {
        let checkbox = try XCTUnwrap(fDescendants(of: controller.view, NSButton.self).first { $0.title == Copy("settings.fadeOut.enable") })
        return (checkbox, try popUp(controller, itemCount: Constants.fadeOutSeconds.count))
    }

    func test_fadeOut_unset_isOffWithDefaultSecondsDisabled() throws {
        let controller = makeLoaded(.effects)
        let (checkbox, seconds) = try fadeOutControls(controller)
        XCTAssertEqual(checkbox.state, .off)
        XCTAssertFalse(seconds.isEnabled)
        XCTAssertEqual(seconds.indexOfSelectedItem, Constants.fadeOutSeconds.firstIndex(of: Constants.defaultFadeOutSeconds))
        withExtendedLifetime(controller) {}
    }

    func test_fadeOut_stored_isShown() throws {
        Persistence.fadeOutInk.value = true
        Persistence.fadeOutSeconds.value = 15
        let controller = makeLoaded(.effects)
        let (checkbox, seconds) = try fadeOutControls(controller)
        XCTAssertEqual(checkbox.state, .on)
        XCTAssertTrue(seconds.isEnabled)
        XCTAssertEqual(seconds.titleOfSelectedItem, "15 s")
        withExtendedLifetime(controller) {}
    }

    func test_fadeOut_toggleSavesAndEnablesSeconds_choosingSecondsSaves() throws {
        let controller = makeLoaded(.effects)
        let (checkbox, seconds) = try fadeOutControls(controller)

        checkbox.state = .on
        try trigger(checkbox)
        XCTAssertEqual(Persistence.fadeOutInk.value, true)
        XCTAssertTrue(seconds.isEnabled)

        seconds.selectItem(at: 3)
        try trigger(seconds)
        XCTAssertEqual(Persistence.fadeOutSeconds.value, Constants.fadeOutSeconds[3])

        checkbox.state = .off
        try trigger(checkbox)
        XCTAssertEqual(Persistence.fadeOutInk.value, false)
        XCTAssertFalse(seconds.isEnabled)
        withExtendedLifetime(controller) {}
    }

    func test_choosingSize_savesIt() throws {
        let controller = makeLoaded(.drawing)
        let popUp = try sizePopUp(controller)
        popUp.selectItem(at: 3)
        try trigger(popUp)
        XCTAssertEqual(Persistence.defaultTextSize.value, Constants.textSizes[3])
        withExtendedLifetime(controller) {}
    }

    // MARK: - Panel background

    // MARK: - Global shortcuts

    private func recorders(_ controller: SettingViewController) -> [ShortcutRecorder] {
        fDescendants(of: controller.view, ShortcutRecorder.self)
    }

    func test_shortcuts_showCurrentCombinations_labelledByAction() {
        shortcutsFixture.shortcuts.setKeyCombo(gControlOptionX, for: .record)
        let recorders = recorders(makeLoaded(.shortcuts))
        XCTAssertEqual(recorders.map(\.title), ["⌥⇥", "⌃⌥X", "⌥P"])
        XCTAssertEqual(recorders.map { $0.accessibilityLabel() }, [Copy("settings.shortcuts.toggleApp"), Copy("settings.shortcuts.record"),
                                                                    Copy("settings.shortcuts.passThrough")])
    }

    func test_recordingNewShortcut_savesAndShowsIt() throws {
        let controller = makeLoaded(.shortcuts)
        let recorder = try XCTUnwrap(recorders(controller).first)

        recorder.recorded.send(gControlOptionX)

        XCTAssertEqual(shortcutsFixture.shortcuts.keyCombo(for: .toggleApp), gControlOptionX)
        XCTAssertEqual(recorder.title, "⌃⌥X")
    }

    func test_recordingTheOtherShortcutsCombination_isRefused() throws {
        let controller = makeLoaded(.shortcuts)
        let recorder = try XCTUnwrap(recorders(controller).first)

        recorder.recorded.send(GlobalShortcuts.Action.record.defaultKeyCombo)

        XCTAssertEqual(shortcutsFixture.shortcuts.keyCombo(for: .toggleApp), GlobalShortcuts.Action.toggleApp.defaultKeyCombo)
        XCTAssertEqual(recorder.title, "⌥⇥")
    }

    func test_whileRecording_globalShortcutsArePaused() throws {
        let controller = makeLoaded(.shortcuts)
        let recorder = try XCTUnwrap(recorders(controller).last)

        recorder.recordingChanged.send(true)
        XCTAssertTrue(shortcutsFixture.shortcuts.isPaused)
        recorder.recordingChanged.send(false)
        XCTAssertFalse(shortcutsFixture.shortcuts.isPaused)
    }

    func test_restoreDefaultsButton_resetsEveryShortcut() throws {
        let controller = makeLoaded(.shortcuts)
        shortcutsFixture.shortcuts.setKeyCombo(gControlOptionX, for: .toggleApp)
        let button = try XCTUnwrap(fDescendants(of: controller.view, NSButton.self).first { $0.title == Copy("settings.shortcuts.restoreDefaults") })

        try trigger(button)

        XCTAssertEqual(shortcutsFixture.shortcuts.keyCombo(for: .toggleApp), GlobalShortcuts.Action.toggleApp.defaultKeyCombo)
        XCTAssertEqual(recorders(controller).map(\.title), ["⌥⇥", "⌥R", "⌥P"])
    }

    func test_preferencesPanel_isLightCustomBox() {
        let box = NSBox.preferencesPanel()
        XCTAssertEqual(box.boxType, .custom)
        XCTAssertEqual(box.borderColor, .gridColor)
        XCTAssertEqual(box.fillColor, NSColor(red: 0.957, green: 0.937, blue: 0.949, alpha: 1))
        XCTAssertEqual(box.appearance?.name, .aqua)
    }
}
