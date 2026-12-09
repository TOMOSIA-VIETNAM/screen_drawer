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

import XCTest
@testable import Screen_Draw

final class DrawingViewTests: XCTestCase {
    private var sandbox: PersistenceSandbox!
    private var view: DrawingView!

    override func setUp() {
        super.setUp()
        sandbox = PersistenceSandbox(keys: ["qd.infoMessageHidden", "qd.lowerToolbarHidden", "qd.lastSelectedArea"])
        view = eMakeDrawingView()
    }

    override func tearDown() {
        view = nil
        sandbox.restore()
        super.tearDown()
    }

    // MARK: - Setup

    func test_init_noSavedPreferences_startsWithEverythingHiddenButToolGroups() {
        XCTAssertTrue(view.eShortcutView.isHidden)
        XCTAssertTrue(view.eMenuView.isHidden)
        XCTAssertTrue(view.eColorView.isHidden)
        XCTAssertTrue(view.eCloseButton.isHidden)
        XCTAssertTrue(view.drawingDetectView.isHidden)
        XCTAssertFalse(view.colorsRadioGroup.isHidden)
        XCTAssertFalse(view.shapesRadioGroup.isHidden)
        XCTAssertFalse(view.mouseDownCanMoveWindow)
        XCTAssertTrue(view.acceptsFirstResponder)
    }

    func test_init_lowerToolbarHiddenSaved_hidesColorAndShapeGroups() {
        Persistence.infoMessageHidden.value = true
        Persistence.lowerToolbarHidden.value = true

        let view = eMakeDrawingView()

        XCTAssertTrue(view.colorsRadioGroup.isHidden)
        XCTAssertTrue(view.shapesRadioGroup.isHidden)
        XCTAssertTrue(view.eShortcutView.isHidden)
    }

    func test_init_lowerToolbarShownSaved_keepsGroupsVisible() {
        Persistence.infoMessageHidden.value = false
        Persistence.lowerToolbarHidden.value = false

        let view = eMakeDrawingView()

        XCTAssertFalse(view.colorsRadioGroup.isHidden)
        XCTAssertFalse(view.shapesRadioGroup.isHidden)
        XCTAssertTrue(view.eShortcutView.isHidden)
    }

    func test_init_buildsToolbar() {
        XCTAssertTrue(view.colorsRadioGroup.superview === view.eColorView)
        XCTAssertTrue(view.shapesRadioGroup.superview === view.eMenuView)
        XCTAssertTrue(view.actionsRadioGroup.superview === view.eMenuView)
        XCTAssertEqual(view.colorsRadioGroup.stack.spacing, 5)
        XCTAssertEqual(view.colorsRadioGroup.buttons.map { $0.representedItem }, Constants.colors.map { $0.color })
        XCTAssertEqual(view.colorsRadioGroup.buttons.map { $0.toolTip },
                       (1...Constants.colors.count).map { Copy("toolbar.color.\($0)") })
        XCTAssertEqual(view.shapesRadioGroup.buttons.map { $0.representedItem }, [.arrow, .line, .rect, .circle, .text, .highlighter, .blur])
        XCTAssertEqual(view.actionsRadioGroup.buttons.map { $0.representedItem }, [.screenshot, .editBrush, .pickerColor])
        XCTAssertEqual(Array(view.actionsRadioGroup.stack.arrangedSubviews.suffix(2)), [view.saveButton, view.recordButton] as [NSView])
        XCTAssertEqual(view.saveButton.representedItem, .save)
        XCTAssertEqual(view.recordButton.representedItem, .record)
        XCTAssertEqual(view.eCloseButton.accessibilityLabel(), Copy("statusMenu.hide"))
        XCTAssertNotNil(view.eCloseButton.image)
    }

    func test_closeButton_followsToolbarVisibility() {
        view.eMenuView.isHidden = false
        XCTAssertFalse(view.eCloseButton.isHidden)

        view.eMenuView.isHidden = true
        XCTAssertTrue(view.eCloseButton.isHidden)
    }

    // MARK: - Showing panels

    func test_showScreenDraw_withoutWindow_showsToolbarAndKeepsAreaReadyToDraw() {
        let brushFrame = view.eBrush.frame

        view.showScreenDraw()

        XCTAssertFalse(view.eMenuView.isHidden)
        XCTAssertFalse(view.eColorView.isHidden)
        XCTAssertFalse(view.eCloseButton.isHidden)
        XCTAssertFalse(view.drawingDetectView.isEditing, "showing Screen Draw again must not block drawing in the area")
        assertEqual(view.eBrush.frame, brushFrame)
    }

    func test_editSelectedArea_turnsMoveAndResizeOn() {
        view.editSelectedArea()
        XCTAssertTrue(view.drawingDetectView.panGesture.isEnabled)
        XCTAssertTrue(view.drawingDetectView.resizePanGesture.isEnabled)
    }

    func test_showScreenDraw_inWindow_movesBrushToMouse() {
        let window = eMakeWindow()
        window.contentView = view

        view.showScreenDraw()

        let mouse = window.mouseLocationOutsideOfEventStream
        assertEqual(eCenter(of: view.eBrush), mouse, accuracy: 1)
        assertEqual(eCenter(of: view.eCursorHalo), mouse, accuracy: 1)
    }

    func test_selectScreenDrawNotification_showsToolbar() {
        NotificationCenter.selectScreenDrawNotification.send()

        XCTAssertFalse(view.eMenuView.isHidden)
        XCTAssertFalse(view.eColorView.isHidden)
    }

    func test_selectShortcutsNotification_showsShortcuts() {
        NotificationCenter.selectShorcutsNotification.send()

        XCTAssertFalse(view.eShortcutView.isHidden)
    }

    func test_shortcutsCloseRequested_hidesAndRemembersIt() {
        view.eShortcutView.isHidden = false

        view.eShortcutView.closeRequested.send()

        XCTAssertTrue(view.eShortcutView.isHidden)
        XCTAssertEqual(Persistence.infoMessageHidden.value, true)
    }

    func test_selectPreferencesNotification_showsPreferences() {
        let panel = NSView()
        view.splitMenuView = panel

        NotificationCenter.selectPrefercentsNotification.send()

        XCTAssertTrue(panel.superview === view)
        XCTAssertFalse(panel.isHidden)
    }

    func test_applicationDidHide_closesShortcutsAndPreferences_withoutPersisting() {
        let panel = NSView()
        view.splitMenuView = panel
        view.showPreferences()
        view.eShortcutView.isHidden = false

        view.perform(NSSelectorFromString("applicationDidHide"))

        XCTAssertTrue(view.eShortcutView.isHidden)
        XCTAssertTrue(panel.isHidden)
        XCTAssertNil(Persistence.infoMessageHidden.value)
    }

    func test_displaySplitMenuView_withoutPanel_doesNothing() {
        let subviewCount = view.subviews.count

        view.displaySplitMenuView(true)

        XCTAssertEqual(view.subviews.count, subviewCount)
    }

    func test_displaySplitMenuView_addsPanelOnce_centered_andTogglesIt() {
        let panel = NSView()
        view.splitMenuView = panel

        view.displaySplitMenuView(true)
        let constraintCount = view.constraints.count
        view.closeSplitMenuView()
        XCTAssertTrue(panel.isHidden)
        view.displaySplitMenuView(true)

        XCTAssertFalse(panel.isHidden)
        XCTAssertTrue(panel.superview === view)
        XCTAssertFalse(panel.translatesAutoresizingMaskIntoConstraints)
        XCTAssertEqual(view.constraints.count, constraintCount)
        let centering = view.constraints.filter { $0.firstItem === panel }.map { $0.firstAttribute }
        XCTAssertEqual(Set(centering), [.centerX, .centerY])
    }

    func test_settingButtonAction_showsPreferences() {
        let panel = NSView()
        view.splitMenuView = panel
        panel.isHidden = true

        view.perform(NSSelectorFromString("onTapSettingButton"))

        XCTAssertTrue(panel.superview === view)
        XCTAssertFalse(panel.isHidden)
    }

    func test_keyboardPressedSlash_togglesShortcuts_andPersists() {
        view.keyboardPressedSlash()
        XCTAssertFalse(view.eShortcutView.isHidden)
        XCTAssertEqual(Persistence.infoMessageHidden.value, false)

        view.keyboardPressedSlash()
        XCTAssertTrue(view.eShortcutView.isHidden)
        XCTAssertEqual(Persistence.infoMessageHidden.value, true)
    }

    func test_keyboardPressedOptionSlash_togglesToolbars() {
        view.keyboardPressedOptionSlash()
        XCTAssertFalse(view.eMenuView.isHidden)
        XCTAssertFalse(view.eColorView.isHidden)

        view.keyboardPressedOptionSlash()
        XCTAssertTrue(view.eMenuView.isHidden)
        XCTAssertTrue(view.eColorView.isHidden)
    }

    func test_configureForScreenshot_hidesChrome_thenRestoresIt() {
        view.configure(forScreenshot: true)
        XCTAssertTrue(view.eMenuView.isHidden)
        XCTAssertTrue(view.eColorView.isHidden)
        XCTAssertTrue(view.eBrush.isHidden)
        XCTAssertTrue(view.eCursorHalo.isHidden)

        view.configure(forScreenshot: false)
        XCTAssertFalse(view.eMenuView.isHidden)
        XCTAssertFalse(view.eColorView.isHidden)
        XCTAssertFalse(view.eBrush.isHidden)
        XCTAssertFalse(view.eCursorHalo.isHidden)
    }

    func test_configureForPassThrough_hidesChromeAndClosesPanels_thenRestoresChrome() {
        let panel = NSView()
        view.splitMenuView = panel
        view.showScreenDraw()
        view.showPreferences()
        view.eShortcutView.isHidden = false

        view.configure(forPassThrough: true)
        XCTAssertTrue(view.eMenuView.isHidden)
        XCTAssertTrue(view.eColorView.isHidden)
        XCTAssertTrue(view.eBrush.isHidden)
        XCTAssertTrue(view.eCursorHalo.isHidden)
        XCTAssertTrue(view.eShortcutView.isHidden)
        XCTAssertTrue(panel.isHidden)
        XCTAssertNil(Persistence.infoMessageHidden.value, "closing the panel for click-through is not the user hiding it")

        view.configure(forPassThrough: false)
        XCTAssertFalse(view.eMenuView.isHidden)
        XCTAssertFalse(view.eColorView.isHidden)
        XCTAssertFalse(view.eBrush.isHidden)
        XCTAssertFalse(view.eCursorHalo.isHidden)
        XCTAssertTrue(view.eShortcutView.isHidden, "panels stay closed")
    }

    func test_configureForPassThrough_offWhileNotOn_leavesHiddenToolbarHidden() {
        view.configure(forPassThrough: false)
        XCTAssertTrue(view.eMenuView.isHidden)
        XCTAssertTrue(view.eColorView.isHidden)
    }

    func test_isPassThroughChanged_reachesCanvas() {
        defer { NotificationCenter.isPassThrough.value = false }
        view.showScreenDraw()

        NotificationCenter.isPassThrough.value = true
        XCTAssertTrue(view.eMenuView.isHidden)

        NotificationCenter.isPassThrough.value = false
        XCTAssertFalse(view.eMenuView.isHidden)
    }

    func test_hideRecommendColor_setsColorBarVisibility() {
        view.hideRecommendColor(false)
        XCTAssertFalse(view.eColorView.isHidden)

        view.hideRecommendColor(true)
        XCTAssertTrue(view.eColorView.isHidden)
    }

    // MARK: - Toolbar buttons

    func test_saveButton_announcesSave() {
        let handler = Handler<Void>()
        var presses = 0
        handler.value(self) { _ in presses += 1 }
        view.saveButtonPressed = handler

        view.saveButton.performClick(nil)

        XCTAssertEqual(presses, 1)
    }

    func test_recordButton_announcesRecord() {
        let handler = Handler<Void>()
        var presses = 0
        handler.value(self) { _ in presses += 1 }
        view.recordButtonPressed = handler

        view.recordButton.performClick(nil)

        XCTAssertEqual(presses, 1)
    }

    func test_buttonHandlers_defaultToAppWideEvents() {
        XCTAssertTrue(view.saveButtonPressed === NotificationCenter.saveButtonPressed)
        XCTAssertTrue(view.recordButtonPressed === NotificationCenter.recordButtonPressed)
    }

    func test_closeButton_whileHidden_keepsScreenDrawHidden() {
        let appDelegate = AppDelegate.shared
        let wasShown = appDelegate.isShowApp
        appDelegate.isShowApp = false
        defer { appDelegate.isShowApp = wasShown }

        view.eCloseButton.performClick(nil)

        XCTAssertFalse(appDelegate.isShowApp)
    }

    // MARK: - Area selection

    func test_areaDrawingFinished_showsAdjustableSelection_andRemembersIt() {
        let area = NSRect(x: 100, y: 120, width: 200, height: 150)
        view.displayAreaDrawingView(true)
        view.areaDrawingView.areaFrame = area

        view.areaDrawingView.isDrawingRect.value = false
        eDrainMainQueue(self)

        let detect = view.drawingDetectView
        XCTAssertFalse(detect.isHidden)
        XCTAssertTrue(detect.superview === view)
        XCTAssertTrue(view.subviews.first === detect)
        assertEqual(detect.frame, view.frame)
        let border = detect.borderWidth
        assertEqual(detect.selectionFrame, area.insetBy(dx: -border / 2, dy: -border / 2))
        XCTAssertTrue(view.areaDrawingView.isHidden)
        assertEqual(view.areaDrawingView.areaFrame, .zero)
        XCTAssertEqual(Persistence.lastSelectedArea.value, NSStringFromRect(detect.selectionFrame))
        XCTAssertFalse(detect.isEditing, "back to the shape tool: drags draw inside the area")
    }

    func test_selectionMovedOrResized_isRemembered() {
        let detect = view.drawingDetectView
        detect.isHidden = false
        detect.restore(selectionFrame: NSRect(x: 40, y: 50, width: 200, height: 100))

        detect.selectionChanged.send()
        eDrainMainQueue(self)

        XCTAssertEqual(Persistence.lastSelectedArea.value, NSStringFromRect(detect.selectionFrame))
    }

    func test_areaDrawingFinished_withEmptyArea_keepsAskingForOne() {
        view.displayAreaDrawingView(true)
        view.areaDrawingView.areaFrame = .zero

        view.areaDrawingView.isDrawingRect.value = false
        eDrainMainQueue(self)

        XCTAssertTrue(view.drawingDetectView.isHidden)
        XCTAssertFalse(view.areaDrawingView.isHidden)
        XCTAssertNil(Persistence.lastSelectedArea.value)
    }

    func test_areaDrawingStarted_doesNothing() {
        view.displayAreaDrawingView(true)

        view.areaDrawingView.isDrawingRect.value = true
        eDrainMainQueue(self)

        XCTAssertTrue(view.drawingDetectView.isHidden)
        XCTAssertNil(Persistence.lastSelectedArea.value)
    }

    func test_areaDrawingFinished_beforeAreaViewWasShown_doesNothing() {
        view.areaDrawingView.isDrawingRect.value = false
        eDrainMainQueue(self)

        XCTAssertTrue(view.drawingDetectView.isHidden)
        XCTAssertNil(Persistence.lastSelectedArea.value)
    }

    func test_restoreLastSelectedArea_nothingSaved_returnsFalse() {
        XCTAssertFalse(view.restoreLastSelectedArea())
        XCTAssertTrue(view.drawingDetectView.isHidden)
    }

    func test_restoreLastSelectedArea_areaAlreadyShown_returnsFalse() {
        Persistence.lastSelectedArea.value = NSStringFromRect(NSRect(x: 10, y: 10, width: 100, height: 100))
        view.drawingDetectView.isHidden = false

        XCTAssertFalse(view.restoreLastSelectedArea())
        XCTAssertNil(view.drawingDetectView.superview)
    }

    func test_restoreLastSelectedArea_emptyRect_returnsFalse() {
        Persistence.lastSelectedArea.value = NSStringFromRect(NSRect(x: 10, y: 10, width: 0, height: 100))

        XCTAssertFalse(view.restoreLastSelectedArea())
        XCTAssertTrue(view.drawingDetectView.isHidden)
    }

    func test_restoreLastSelectedArea_rectBeyondScreenAndBorder_returnsFalse() {
        let border = view.drawingDetectView.borderWidth
        Persistence.lastSelectedArea.value = NSStringFromRect(NSRect(x: -border - 1, y: 0, width: 100, height: 100))

        XCTAssertFalse(view.restoreLastSelectedArea())
        XCTAssertTrue(view.drawingDetectView.isHidden)
    }

    func test_restoreLastSelectedArea_rectReachingIntoBorder_restoresIt() {
        let border = view.drawingDetectView.borderWidth
        let saved = NSRect(x: -border, y: -border, width: 800 + 2 * border, height: 600 + 2 * border)
        Persistence.lastSelectedArea.value = NSStringFromRect(saved)

        XCTAssertTrue(view.restoreLastSelectedArea())

        let detect = view.drawingDetectView
        XCTAssertFalse(detect.isHidden)
        XCTAssertTrue(view.subviews.first === detect)
        assertEqual(detect.frame, view.frame)
        assertEqual(detect.selectionFrame, saved)
        XCTAssertTrue(view.areaDrawingView.isHidden)
        XCTAssertTrue(view.areaDrawingView.superview === view)
    }

    func test_rememberSelectedArea_whileHidden_savesNothing() {
        view.rememberSelectedArea()

        XCTAssertNil(Persistence.lastSelectedArea.value)
    }

    func test_rememberSelectedArea_whileShown_savesSelection() {
        let selection = NSRect(x: 5, y: 6, width: 70, height: 80)
        view.drawingDetectView.restore(selectionFrame: selection)
        view.drawingDetectView.isHidden = false

        view.rememberSelectedArea()

        XCTAssertEqual(Persistence.lastSelectedArea.value, NSStringFromRect(selection))
    }

    func test_displayAreaDrawingView_addsFillingViewOnce_andToggles() {
        view.displayAreaDrawingView(true)
        let area = view.areaDrawingView
        XCTAssertTrue(area.superview === view)
        XCTAssertTrue(area.firstDisplay)
        XCTAssertFalse(area.isHidden)
        XCTAssertEqual(view.constraints.filter { $0.firstItem === area || $0.secondItem === area }.count, 4)

        area.firstDisplay = false
        view.displayAreaDrawingView(false)

        XCTAssertTrue(area.isHidden)
        XCTAssertFalse(area.firstDisplay)
        XCTAssertEqual(view.constraints.filter { $0.firstItem === area || $0.secondItem === area }.count, 4)
    }

    func test_getFrameAreaViewScreenshot_isAreaDrawingFrame() {
        let area = NSRect(x: 1, y: 2, width: 3, height: 4)
        view.areaDrawingView.areaFrame = area

        assertEqual(view.getFrameAreaViewScreenshot(), area)
    }

    // MARK: - Panels

    func test_displaySliderBrushView_addsSizedSliderOnce_andToggles() {
        let slider = view.sliderBrushView

        view.displaySliderBrushView(true)
        XCTAssertTrue(slider.superview === view)
        XCTAssertFalse(slider.isHidden)
        let constraints = view.constraints.filter { $0.firstItem === slider }
        XCTAssertEqual(constraints.count, 2)
        let size = slider.constraints.filter { $0.firstItem === slider && $0.secondItem == nil }
        XCTAssertEqual(size.first { $0.firstAttribute == .width }?.constant, 200)
        XCTAssertEqual(size.first { $0.firstAttribute == .height }?.constant, 50)

        view.displaySliderBrushView(false)
        XCTAssertTrue(slider.isHidden)
        XCTAssertEqual(view.constraints.filter { $0.firstItem === slider }.count, 2)
    }

    func test_getHeightMenuView_isToolbarHeight() {
        view.eMenuView.frame = NSRect(x: 0, y: 0, width: 60, height: 321)

        XCTAssertEqual(view.getHeightMenuView(), 321)
    }

    // MARK: - Drawing

    func test_redraw_marksViewForDisplay() {
        let window = eMakeWindow()
        window.contentView = view
        view.needsDisplay = false

        view.redraw(renderables: [])

        XCTAssertTrue(view.needsDisplay)
    }

    func test_draw_newText_isPlacedAtMouse_andStartsEditing() {
        view.mouseMoved(with: eMouseEvent(.mouseMoved, at: CGPoint(x: 210, y: 320)))
        XCTAssertEqual(view.currentMouseLocation, CGPoint(x: 210, y: 320))
        let text = RenderableText(origin: .zero)
        view.redraw(renderables: [text])

        eWithGraphicsContext { view.draw(view.bounds) }

        XCTAssertTrue(text.superview === view)
        XCTAssertLessThan(view.subviews.firstIndex(of: text)!, view.subviews.firstIndex(of: view.eShortcutView)!)
        XCTAssertTrue(text.isPlaced)
        assertEqual(text.frame.origin, CGPoint(x: 210, y: 320))
        XCTAssertTrue(view.isEditingText)
    }

    func test_draw_textEndsEditing_stopsEditing() {
        let text = RenderableText(origin: .zero)
        view.redraw(renderables: [text])
        eWithGraphicsContext { view.draw(view.bounds) }

        text.didEndEditing?()

        XCTAssertFalse(view.isEditingText)
    }

    func test_draw_placedText_beginningToEditLater_startsEditing() {
        let text = RenderableText(origin: .zero)
        text.isPlaced = true
        view.redraw(renderables: [text])
        eWithGraphicsContext { view.draw(view.bounds) }
        XCTAssertFalse(view.isEditingText)

        text.didBeginEditing?()

        XCTAssertTrue(view.isEditingText)
    }

    func test_draw_placedText_isAddedWithoutMovingOrEditing() {
        view.currentMouseLocation = CGPoint(x: 400, y: 400)
        let text = RenderableText(origin: .zero)
        text.isPlaced = true
        text.setFrameOrigin(CGPoint(x: 12, y: 34))
        view.redraw(renderables: [text])

        eWithGraphicsContext { view.draw(view.bounds) }

        XCTAssertTrue(text.superview === view)
        assertEqual(text.frame.origin, CGPoint(x: 12, y: 34))
        XCTAssertFalse(view.isEditingText)
    }

    func test_draw_textAlreadyInView_isNotReAdded() {
        let text = RenderableText(origin: .zero)
        text.isPlaced = true
        view.addSubview(text)
        let index = view.subviews.firstIndex(of: text)
        view.redraw(renderables: [text])

        eWithGraphicsContext { view.draw(view.bounds) }

        XCTAssertEqual(view.subviews.firstIndex(of: text), index)
        XCTAssertNotNil(text.didBeginEditing)
    }

    /// Draws `line` through the canvas into a bitmap the size of the view and returns the strongest alpha along the line's middle
    private func strokeAlpha(of line: RenderableLine) throws -> CGFloat {
        view.redraw(renderables: [line])
        let rep = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 800, pixelsHigh: 600, bitsPerSample: 8,
                                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        view.draw(view.bounds)
        NSGraphicsContext.restoreGraphicsState()
        // The line runs at y = 300 from the bottom, i.e. around row 299 from the top
        return try (298...301).map { try XCTUnwrap(rep.colorAt(x: 200, y: $0)).alphaComponent }.max() ?? 0
    }

    func test_draw_fadingDrawing_isPaintedAtItsOpacity() throws {
        func makeLine(opacity: CGFloat) -> RenderableLine {
            let line = RenderableLine(origin: CGPoint(x: 100, y: 300), isArrow: false)
            line.mouseMoved(to: CGPoint(x: 200, y: 300))
            line.mouseMoved(to: CGPoint(x: 300, y: 300))
            line.strokeColor = .red
            line.fillColor = nil
            line.opacity = opacity
            return line
        }

        let solid = try strokeAlpha(of: makeLine(opacity: 1))
        let faded = try strokeAlpha(of: makeLine(opacity: 0.5))
        let gone = try strokeAlpha(of: makeLine(opacity: 0))

        XCTAssertEqual(solid, 1, accuracy: 0.02)
        XCTAssertEqual(faded, 0.5, accuracy: 0.05)
        XCTAssertEqual(gone, 0, accuracy: 0.01)
    }

    func test_draw_rectAndCircle_becomeSubviews_lineDoesNot() {
        let rect = RenderableRect(origin: CGPoint(x: 10, y: 10))
        let circle = RenderableCircle(center: CGPoint(x: 50, y: 50))
        let line = RenderableLine(origin: CGPoint(x: 5, y: 5), isArrow: true)
        view.redraw(renderables: [rect, circle, line])

        eWithGraphicsContext { view.draw(view.bounds) }

        let shortcutIndex = view.subviews.firstIndex(of: view.eShortcutView)!
        XCTAssertTrue(rect.superview === view)
        XCTAssertTrue(circle.superview === view)
        XCTAssertNil(line.superview)
        XCTAssertLessThan(view.subviews.firstIndex(of: rect)!, shortcutIndex)
        XCTAssertLessThan(view.subviews.firstIndex(of: circle)!, shortcutIndex)
    }

    func test_draw_rectAlreadyInView_isNotReAdded() {
        let rect = RenderableRect(origin: CGPoint(x: 10, y: 10))
        view.addSubview(rect)
        let count = view.subviews.count
        view.redraw(renderables: [rect])

        eWithGraphicsContext { view.draw(view.bounds) }

        XCTAssertEqual(view.subviews.count, count)
        XCTAssertTrue(view.subviews.last === rect)
    }

    // MARK: - Events

    func test_performKeyEquivalent_returnsHandlerAnswer() {
        let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                                     context: nil, characters: "a", charactersIgnoringModifiers: "a",
                                     isARepeat: false, keyCode: 0)!
        XCTAssertFalse(view.performKeyEquivalent(with: event))

        view.keyEquivalentHandler.action = { $0.keyCode == 0 }

        XCTAssertTrue(view.performKeyEquivalent(with: event))
    }

    func test_updateBrushForEvent_centersBrushAndHaloOnEvent() {
        view.updateBrush(for: eMouseEvent(.mouseMoved, at: CGPoint(x: 300, y: 200)))

        assertEqual(eCenter(of: view.eBrush), CGPoint(x: 300, y: 200))
        assertEqual(eCenter(of: view.eCursorHalo), CGPoint(x: 300, y: 200))
    }

    func test_modelIsTracking_hidesBrushAndHalo() {
        let window = eMakeWindow()
        window.contentView = view
        view.needsDisplay = false
        view.model(isTracking: true)
        XCTAssertTrue(view.eBrush.isHidden)
        XCTAssertTrue(view.eCursorHalo.isHidden)
        XCTAssertTrue(view.needsDisplay)

        view.model(isTracking: false)
        XCTAssertFalse(view.eBrush.isHidden)
        XCTAssertFalse(view.eCursorHalo.isHidden)
    }

    func test_modelIsTracking_keepsToolbarsOpaque() {
        view.model(isTracking: true)
        XCTAssertEqual(view.eMenuView.alphaValue, 1)
        XCTAssertEqual(view.eCloseButton.alphaValue, 1)
        XCTAssertEqual(view.eColorView.alphaValue, 1)
    }

    // MARK: - Selection bindings

    func test_keyboardSelectedColor_selectsThatColor_andTintsTools() {
        view.keyboard(selectedColor: 3)

        let color = Constants.colors[3].color
        XCTAssertEqual(view.colorsRadioGroup.selectedItem.value, color)
        XCTAssertEqual(view.colorsRadioGroup.buttons[3].radioState, .selected)
        XCTAssertEqual(view.eBrush.layer?.backgroundColor, color.cgColor)
        XCTAssertEqual(view.eHaloRing.borderColor, color.withAlphaComponent(0.8).cgColor)
        view.shapesRadioGroup.buttons.forEach { XCTAssertEqual($0.tintColor, color) }
        view.actionsRadioGroup.buttons.forEach { XCTAssertEqual($0.tintColor, color) }
    }

    func test_updateSelectedColor_colorsBrushSlider() {
        view.update(selectedColor: .systemPurple)

        XCTAssertEqual(view.eBrush.layer?.backgroundColor, NSColor.systemPurple.cgColor)
        let slider = eFirstSubview(of: NSSlider.self, in: view.sliderBrushView)
        XCTAssertEqual(slider?.trackFillColor, .systemPurple)
    }

    func test_keyboardSelectedShape_selectsShape_andLocksAreaGestures() {
        view.drawingDetectView.disableGesture(false)

        view.keyboard(selectedShape: 2)

        XCTAssertEqual(view.shapesRadioGroup.selectedItem.value, .rect)
        XCTAssertEqual(view.shapesRadioGroup.buttons[2].radioState, .selected)
        XCTAssertFalse(view.drawingDetectView.panGesture.isEnabled)
        XCTAssertFalse(view.drawingDetectView.resizePanGesture.isEnabled)
    }

    func test_setModified_updatesEveryShapeButton() {
        view.set(modified: true)
        XCTAssertTrue(view.shapesRadioGroup.buttons.allSatisfy { $0.modified })

        view.set(modified: false)
        XCTAssertTrue(view.shapesRadioGroup.buttons.allSatisfy { !$0.modified })
    }

    func test_resetStateColorGroup_selectsOnlyMatchingColor() {
        view.keyboard(selectedColor: 0)

        view.resetStateColorGroup(colorSelected: Constants.colors[2].color)

        XCTAssertEqual(view.colorsRadioGroup.buttons.map { $0.radioState }, [.normal, .normal, .selected, .normal, .normal])
    }

    func test_resetStateColorGroup_unknownColor_deselectsAll() {
        view.keyboard(selectedColor: 1)

        view.resetStateColorGroup(colorSelected: .brown)

        XCTAssertTrue(view.colorsRadioGroup.buttons.allSatisfy { $0.radioState == .normal })
    }

    // MARK: - Brush size

    func test_brushWidthChange_resizesBrushAndHalo_keepingCenter() {
        view.updateBrush(for: eMouseEvent(.mouseMoved, at: CGPoint(x: 100, y: 100)))

        view.sliderBrushView.onchangedValue.value = 20

        XCTAssertEqual(view.eBrush.frame.size, NSSize(width: 20, height: 20))
        XCTAssertEqual(view.eBrush.layer?.cornerRadius, 10)
        XCTAssertEqual(view.eCursorHalo.frame.size, NSSize(width: 36, height: 36))
        assertEqual(view.eHaloRing.frame, NSRect(x: 0, y: 0, width: 36, height: 36))
        XCTAssertEqual(view.eHaloRing.cornerRadius, 18)
        assertEqual(eCenter(of: view.eBrush), CGPoint(x: 100, y: 100))
        assertEqual(eCenter(of: view.eCursorHalo), CGPoint(x: 100, y: 100))
    }

    func test_brushWidthChange_smallBrush_keepsMinimumHalo() {
        view.update(brushWidth: 4)

        XCTAssertEqual(view.eBrush.frame.size, NSSize(width: 4, height: 4))
        XCTAssertEqual(view.eCursorHalo.frame.size, NSSize(width: 28, height: 28))
        XCTAssertEqual(view.eHaloRing.cornerRadius, 14)
    }

    // MARK: - Cursor halo

    func test_cursorHalo_isWhiteRingAroundBrush() {
        XCTAssertEqual(view.eHaloRing.borderWidth, 2)
        assertEqual(eCenter(of: view.eCursorHalo), eCenter(of: view.eBrush))
    }

    func test_cursorHaloPulse_motionAllowed_pulsesForever() {
        view.updateCursorHaloPulse(reduceMotion: false)

        let pulse = view.eHaloRing.animation(forKey: "pulse") as? CAAnimationGroup
        XCTAssertEqual(pulse?.animations?.compactMap { ($0 as? CABasicAnimation)?.keyPath }, ["transform.scale", "opacity"])
        XCTAssertEqual(pulse?.duration, 0.9)
        XCTAssertEqual(pulse?.autoreverses, true)
        XCTAssertEqual(pulse?.repeatCount, .infinity)
    }

    func test_cursorHaloPulse_reduceMotion_stopsPulsing() {
        view.updateCursorHaloPulse(reduceMotion: false)

        view.updateCursorHaloPulse(reduceMotion: true)

        XCTAssertNil(view.eHaloRing.animation(forKey: "pulse"))
    }
}
