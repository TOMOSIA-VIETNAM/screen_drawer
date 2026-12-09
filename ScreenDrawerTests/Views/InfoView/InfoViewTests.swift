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

final class InfoViewTests: XCTestCase {
    private var saveFolder: FFakeSaveFolder!
    private var shortcutsFixture: GShortcutsFixture!

    private final class ResponderSpy: NSResponder {
        var mouseEvents = 0
        override func mouseDown(with event: NSEvent) { mouseEvents += 1 }
        override func mouseDragged(with event: NSEvent) { mouseEvents += 1 }
        override func mouseUp(with event: NSEvent) { mouseEvents += 1 }
    }

    override func setUp() {
        super.setUp()
        saveFolder = FFakeSaveFolder()
        shortcutsFixture = GShortcutsFixture()
    }

    override func tearDown() {
        shortcutsFixture.restore()
        shortcutsFixture = nil
        saveFolder = nil
        super.tearDown()
    }

    private func linkyTexts(_ view: InfoView) -> [LinkyTextView] {
        fDescendants(of: view, LinkyTextView.self)
    }

    private func closeButton(_ view: InfoView) throws -> NSButton {
        try XCTUnwrap(fDescendants(of: view, NSButton.self).first { $0.toolTip == Copy("info.close") })
    }

    private func description(_ key: String, location: String) -> String {
        Copy(key, location) + location
    }

    func test_init_showsTitleAndAllShortcuts() {
        let view = InfoView(saveFolder: saveFolder, shortcuts: shortcutsFixture.shortcuts)
        let shortcuts = fDescendants(of: view, NSTextField.self).map { $0.stringValue }
        ["numbers", "letters", "backspace", "slash", "opt_slash", "quit", "screenshot.clipboard", "screenshot", "esc"]
            .forEach { XCTAssertTrue(shortcuts.contains(Copy("info.shortcut.\($0)")), $0) }
        XCTAssertTrue(shortcuts.contains("⌥⇥"))
        XCTAssertTrue(shortcuts.contains("⌥R"))
        XCTAssertTrue(shortcuts.contains("⌥P"))
        XCTAssertTrue(linkyTexts(view).contains { $0.string == Copy("info.shortcut.passThrough.info") })
        let title = linkyTexts(view).first
        XCTAssertEqual(title?.string, Copy("info.title"))
        XCTAssertEqual(title?.alignment, .center)
    }

    func test_globalShortcutChanged_updatesItsLabelOnly() {
        let view = InfoView(saveFolder: saveFolder, shortcuts: shortcutsFixture.shortcuts)

        shortcutsFixture.shortcuts.setKeyCombo(gControlOptionX, for: .record)

        let shortcuts = fDescendants(of: view, NSTextField.self).map { $0.stringValue }
        XCTAssertTrue(shortcuts.contains("⌃⌥X"))
        XCTAssertFalse(shortcuts.contains("⌥R"))
        XCTAssertTrue(shortcuts.contains("⌥⇥"))
    }

    func test_init_convenience_usesScreenshotter() {
        let view = InfoView()
        let select = Copy("info.shortcut.screenshot.info.select")
        let location = Screenshotter.shared.screenshotDirectory?.pathByAddingTildeIfPossible ?? select
        XCTAssertTrue(linkyTexts(view).contains { $0.string == description("info.shortcut.screenshot.info", location: location) })
    }

    func test_initCoder_buildsSamePanel() throws {
        let view = try XCTUnwrap(fDecode(InfoView.self, archiving: NSVisualEffectView()))
        XCTAssertNoThrow(try closeButton(view))
        XCTAssertEqual(linkyTexts(view).first?.string, Copy("info.title"))
    }

    func test_init_appearanceIsDarkHUD() {
        let view = InfoView(saveFolder: saveFolder)
        XCTAssertEqual(view.appearance?.name, .darkAqua)
        XCTAssertEqual(view.material, .hudWindow)
        XCTAssertEqual(view.blendingMode, .behindWindow)
        XCTAssertEqual(view.layer?.cornerRadius, 20)
    }

    func test_noSaveFolder_descriptionsAskToSelectOne() {
        let view = InfoView(saveFolder: saveFolder)
        let select = Copy("info.shortcut.screenshot.info.select")
        let texts = linkyTexts(view).map { $0.string }
        XCTAssertTrue(texts.contains(description("info.shortcut.screenshot.info", location: select)))
        XCTAssertTrue(texts.contains(description("info.shortcut.recording.info", location: select)))
    }

    func test_saveFolderChanged_updatesScreenshotAndRecordingDescriptions() {
        let view = InfoView(saveFolder: saveFolder)
        let folder = FileManager.default.temporaryDirectory
        saveFolder.screenshotDirectory = folder

        saveFolder.screenshotLocationChangedHandler.send()

        let path = folder.pathByAddingTildeIfPossible
        let texts = linkyTexts(view).map { $0.string }
        XCTAssertTrue(texts.contains(description("info.shortcut.screenshot.info", location: path)))
        XCTAssertTrue(texts.contains(description("info.shortcut.recording.info", location: path)))
    }

    func test_saveLocationLink_opensFolderPicker() throws {
        let view = InfoView(saveFolder: saveFolder)
        let label = try XCTUnwrap(linkyTexts(view).first { $0.string.contains(Copy("info.shortcut.screenshot.info.select")) })
        let link = try XCTUnwrap(label.attributedString().attribute(.link, at: label.string.count - 1, effectiveRange: nil) as? URL)
        XCTAssertEqual(link, InfoView.Links.saveLocation.rawValue)

        label.linkHandler.send(link)

        XCTAssertEqual(saveFolder.pickerCalls, 1)
    }

    func test_titleLinks_areHandledToo() throws {
        let view = InfoView(saveFolder: saveFolder)
        let title = try XCTUnwrap(linkyTexts(view).first)
        title.linkHandler.send(InfoView.Links.saveLocation.rawValue)
        XCTAssertEqual(saveFolder.pickerCalls, 1)
    }

    func test_otherLinks_doNothing() throws {
        let view = InfoView(saveFolder: saveFolder)
        let label = try XCTUnwrap(linkyTexts(view).last)
        label.linkHandler.send(InfoView.Links.github.rawValue)
        label.linkHandler.send(try XCTUnwrap(URL(string: "https://example.com")))
        XCTAssertEqual(saveFolder.pickerCalls, 0)
    }

    func test_closeButton_requestsClose() throws {
        let view = InfoView(saveFolder: saveFolder)
        var closes = 0
        view.closeRequested.value(self) { closes += 1 }
        let button = try closeButton(view)
        XCTAssertTrue(NSApp.sendAction(try XCTUnwrap(button.action), to: button.target, from: button))
        XCTAssertEqual(closes, 1)
        XCTAssertEqual(button.accessibilityLabel(), Copy("info.close"))
    }

    func test_closeImage_usesSymbolWhenAvailableElseStopIcon() {
        let fallback = InfoView.closeImage(systemSymbolName: "no.such.symbol.screen-draw")
        XCTAssertEqual(fallback.name(), NSImage.stopProgressFreestandingTemplateName)
        let symbol = InfoView.closeImage(systemSymbolName: "xmark.circle.fill")
        XCTAssertNotEqual(symbol.name(), NSImage.stopProgressFreestandingTemplateName)
        XCTAssertEqual(symbol.accessibilityDescription, Copy("info.close"))
    }

    func test_mouseEvents_areSwallowedSoTheyDoNotDrawOnCanvas() {
        let view = InfoView(saveFolder: saveFolder)
        let spy = ResponderSpy()
        view.nextResponder = spy

        view.mouseDown(with: fMouseEvent(.leftMouseDown, at: .zero))
        view.mouseDragged(with: fMouseEvent(.leftMouseDragged, at: .zero))
        view.mouseUp(with: fMouseEvent(.leftMouseUp, at: .zero))

        XCTAssertEqual(spy.mouseEvents, 0)
    }
}
