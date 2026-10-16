//
//  DrawingViewControllerTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import Carbon.HIToolbox
import XCTest
@testable import Screen_Draw

final class DrawingViewControllerTests: XCTestCase {
    private var sandbox: PersistenceSandbox!
    private var controller: DrawingViewController!
    private var window: NSWindow!

    private var canvas: DrawingView { controller.canvas }
    private var model: DrawingViewModel { controller.model }

    override func setUp() {
        super.setUp()
        sandbox = PersistenceSandbox(keys: dDrawingPersistenceKeys)
    }

    override func tearDown() {
        if NSColorPanel.sharedColorPanelExists, NSColorPanel.shared.isVisible {
            NSColorPanel.shared.close()
        }
        // NSColorPanel does not retain its target: clear it before the controller is released
        if NSColorPanel.sharedColorPanelExists {
            NSColorPanel.shared.setTarget(nil)
            NSColorPanel.shared.setAction(nil)
        }
        window?.close()
        window = nil
        controller = nil
        drainMainQueue()
        sandbox.restore()
        super.tearDown()
    }

    // MARK: - Helpers

    /// Loads the controller from the storyboard and hosts it in an off-screen window.
    private func load(frame: CGRect = CGRect(x: 0, y: 0, width: 1200, height: 800)) {
        controller = makeDDrawingController()
        window = makeDWindow(for: controller, frame: frame)
    }

    /// Lets the `DispatchQueue.main.async` blocks scheduled by the bindings run.
    private func drainMainQueue() {
        let drained = expectation(description: "main queue drained")
        DispatchQueue.main.async { DispatchQueue.main.async { drained.fulfill() } }
        wait(for: [drained], timeout: 2)
    }

    /// A point (window coordinates) where the canvas itself, not one of its subviews, is hit.
    private func emptyCanvasPoint() -> CGPoint? {
        for x in stride(from: canvas.bounds.maxX - 5, to: 0, by: -37) {
            for y in stride(from: 5, to: canvas.bounds.maxY, by: 37) {
                let point = CGPoint(x: x, y: y)
                if canvas.hitTest(point) === canvas { return point }
            }
        }
        return nil
    }

    private func windowPoint(centerOf view: NSView) -> CGPoint {
        view.convert(CGPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil)
    }

    // MARK: - viewDidLoad / viewDidAppear

    func test_viewDidLoad_wiresModelAndMenu() {
        load()
        XCTAssertTrue(model.view === canvas)
        XCTAssertNotNil(controller.menuSplitVC)
        XCTAssertTrue(controller.children.contains { $0 === controller.menuSplitVC })
        XCTAssertTrue(canvas.splitMenuView === controller.menuSplitVC?.view)
    }

    func test_viewDidLoad_restoresSavedColor() {
        Persistence.defaultColorIndex.value = 2
        load()
        XCTAssertEqual(model.selectedColor, canvas.colorsRadioGroup.selectedItem.value)
        XCTAssertEqual(canvas.colorsRadioGroup.selectedItem.value, canvas.colorsRadioGroup.buttons[2].representedItem)
        XCTAssertEqual(Persistence.lastSelectedColorIndex.value, 2)
    }

    func test_viewDidAppear_usesWindowUndoManager() {
        load()
        controller.viewDidAppear()
        XCTAssertNotNil(controller.undoManager)
        XCTAssertTrue(model.undoManager === controller.undoManager)
    }

    // MARK: - Screen changes

    func test_screenChanged_movesWindowToScreen() throws {
        let screen = try requireDScreen()
        load()
        controller.screenChanged(to: screen)
        assertEqual(window.frame, screen.frame)
    }

    func test_screenChanged_nil_keepsWindowFrame() {
        load()
        let frame = window.frame
        controller.screenChanged(to: nil)
        assertEqual(window.frame, frame)
    }

    // MARK: - Mouse forwarding

    func test_mouseDownAndUp_forwardToModel() {
        load()
        model.selectedShape = .rect
        model.undoManager.groupsByEvent = false
        model.undoManager.beginUndoGrouping()
        controller.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 300, y: 300)))
        model.undoManager.endUndoGrouping()
        XCTAssertTrue(model.isTracking.value)
        XCTAssertTrue(model.drawings.value.last is RenderableRect)

        controller.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 300, y: 300)))
        XCTAssertFalse(model.isTracking.value)
    }

    func test_mouseDragged_areaHidden_forwardsToModel() {
        load()
        canvas.drawingDetectView.isHidden = true
        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 321, y: 123)))
        assertEqual(model.currentMouseLocation, CGPoint(x: 321, y: 123))
    }

    func test_mouseDragged_areaShown_forwardsOnlyInsideSelectedArea() {
        Persistence.lastSelectedArea.value = NSStringFromRect(CGRect(x: 200, y: 200, width: 300, height: 200))
        load()
        XCTAssertTrue(canvas.restoreLastSelectedArea())
        canvas.layoutSubtreeIfNeeded()
        let inside = windowPoint(centerOf: canvas.drawingDetectView.areaView)
        XCTAssertTrue(canvas.hitTest(inside) === canvas.drawingDetectView.areaView)

        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 5, y: 5)))
        assertEqual(model.currentMouseLocation, .zero)

        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: inside))
        assertEqual(model.currentMouseLocation, inside)
    }

    func test_mouseMoved_overCanvas_forwardsToModel() throws {
        load()
        let point = try XCTUnwrap(emptyCanvasPoint())
        controller.mouseMoved(with: makeDMouseEvent(.mouseMoved, at: point))
        assertEqual(model.currentMouseLocation, point)
    }

    func test_mouseMoved_overSubview_doesNotForward() {
        load()
        let overlay = NSView(frame: CGRect(x: 500, y: 300, width: 100, height: 100))
        canvas.addSubview(overlay)
        let point = CGPoint(x: 550, y: 350)
        XCTAssertTrue(canvas.hitTest(point) === overlay)

        controller.mouseMoved(with: makeDMouseEvent(.mouseMoved, at: point))

        assertEqual(model.currentMouseLocation, .zero)
    }

    // MARK: - Keyboard forwarding

    func test_keyDownAndUp_forwardToModel() {
        load()
        controller.keyDown(with: makeDKeyEvent(kVK_ANSI_2))
        XCTAssertEqual(Persistence.lastSelectedColorIndex.value, 1)
        XCTAssertEqual(model.selectedColor, canvas.colorsRadioGroup.buttons[1].representedItem)

        controller.keyDown(with: makeDKeyEvent(kVK_Space))
        XCTAssertTrue(model.enableTranslation)
        controller.keyUp(with: makeDKeyEvent(kVK_Space, type: .keyUp))
        XCTAssertFalse(model.enableTranslation)
    }

    func test_slash_togglesShortcutPanel() {
        load()
        controller.keyDown(with: makeDKeyEvent(kVK_ANSI_Slash))
        XCTAssertEqual(Persistence.infoMessageHidden.value, false)
        controller.keyDown(with: makeDKeyEvent(kVK_ANSI_Slash))
        XCTAssertEqual(Persistence.infoMessageHidden.value, true)
    }

    func test_optionSlash_togglesToolbar() throws {
        load()
        let menu = try XCTUnwrap(canvas.subviews.first { $0 is MenuView })
        let wasHidden = menu.isHidden
        controller.keyDown(with: makeDKeyEvent(kVK_ANSI_Slash, .option))
        XCTAssertEqual(menu.isHidden, !wasHidden)
    }

    func test_screenshotHandler_hidesAndRestoresChrome() throws {
        let handler = Handler<Bool>()
        controller = makeDDrawingController { $0.configureForScreenshotHandler = handler }
        window = makeDWindow(for: controller, frame: CGRect(x: 0, y: 0, width: 1200, height: 800))
        let menu = try XCTUnwrap(canvas.subviews.first { $0 is MenuView })

        handler.send(true)
        XCTAssertTrue(menu.isHidden)
        XCTAssertTrue(canvas.textBarView.isHidden)

        handler.send(false)
        XCTAssertFalse(menu.isHidden)
    }

    func test_settingsCloseRequest_hidesSettings() throws {
        load()
        canvas.displaySplitMenuView(true)
        XCTAssertEqual(canvas.splitMenuView?.isHidden, false)

        try XCTUnwrap(controller.menuSplitVC).closeRequested.send()

        XCTAssertEqual(canvas.splitMenuView?.isHidden, true)
    }

    func test_flagsChanged_forwardsWithoutSideEffects() {
        load()
        controller.flagsChanged(with: makeDKeyEvent(kVK_Shift, .shift, type: .flagsChanged))
        XCTAssertFalse(model.enableTranslation)
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_performKeyEquivalent_onlyKnownKeys() {
        load()
        XCTAssertTrue(controller.performKeyEquivalent(with: makeDKeyEvent(kVK_Escape)))
        XCTAssertFalse(controller.performKeyEquivalent(with: makeDKeyEvent(kVK_Tab)))
        // The canvas asks the controller through its keyEquivalentHandler
        XCTAssertTrue(canvas.performKeyEquivalent(with: makeDKeyEvent(kVK_ANSI_L)))
        XCTAssertFalse(canvas.performKeyEquivalent(with: makeDKeyEvent(kVK_ANSI_Z)))
    }

    // MARK: - Bindings

    func test_brushSlider_updatesModelBrushWidth() {
        load()
        canvas.sliderBrushView.onchangedValue.value = 12
        XCTAssertEqual(model.brushWidth, 12)
    }

    func test_textAlignment_updatesFocusedText() {
        load()
        let text = RenderableText(origin: .zero)
        canvas.renderableTextFocus = text
        canvas.textBarView.textAlignmentRadioGroup.selectedItem.value = .center
        XCTAssertEqual(text.textAlign, .center)
    }

    func test_selectShape_beforeAppear_updatesModelOnly() {
        load()
        model.selectedAction = .setting
        model.enableModification.value = true
        canvas.shapesRadioGroup.selectedItem.value = .rect
        XCTAssertEqual(model.selectedShape, .rect)
        XCTAssertEqual(model.selectedAction, .none)
        XCTAssertEqual(canvas.actionsRadioGroup.selectedItem.value, DrawingViewModel.Action.none)

        drainMainQueue()
        XCTAssertTrue(model.enableModification.value, "no deferred UI update before viewDidAppear")
    }

    func test_selectShape_afterAppear_hidesPanelsAndSetsModification() {
        load()
        controller.viewDidAppear()
        canvas.displaySliderBrushView(true)
        canvas.displaySplitMenuView(true)

        canvas.shapesRadioGroup.selectedItem.value = .circle
        drainMainQueue()

        XCTAssertFalse(model.enableModification.value)
        XCTAssertTrue(canvas.sliderBrushView.isHidden)
        XCTAssertTrue(canvas.splitMenuView?.isHidden ?? false)
        XCTAssertTrue(canvas.textBarView.isHidden)
        XCTAssertTrue(canvas.areaDrawingView.isHidden)

        canvas.shapesRadioGroup.selectedItem.value = .arrow
        drainMainQueue()
        XCTAssertTrue(model.enableModification.value)
    }

    func test_selectAction_beforeAppear_onlySetsModel() {
        load()
        canvas.actionsRadioGroup.selectedItem.value = .editBrush
        XCTAssertEqual(model.selectedAction, .editBrush)
        drainMainQueue()
        XCTAssertNil(canvas.sliderBrushView.superview)
    }

    func test_selectAction_editBrush_showsSlider() {
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .editBrush
        drainMainQueue()
        XCTAssertFalse(canvas.sliderBrushView.isHidden)
        XCTAssertTrue(canvas.splitMenuView?.isHidden ?? false)
    }

    func test_selectAction_setting_showsSettings() {
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .setting
        drainMainQueue()
        XCTAssertEqual(model.selectedAction, .setting)
        XCTAssertEqual(canvas.splitMenuView?.isHidden, false)
        XCTAssertTrue(canvas.sliderBrushView.isHidden)
    }

    func test_selectAction_screenshot_withoutSavedArea_asksForNewArea() {
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()
        XCTAssertFalse(canvas.areaDrawingView.isHidden)
        XCTAssertTrue(canvas.drawingDetectView.isHidden)
    }

    func test_selectAction_screenshot_withSavedArea_restoresIt() {
        Persistence.lastSelectedArea.value = NSStringFromRect(CGRect(x: 100, y: 100, width: 200, height: 150))
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()
        XCTAssertFalse(canvas.drawingDetectView.isHidden)
        XCTAssertTrue(canvas.areaDrawingView.superview == nil || canvas.areaDrawingView.isHidden)
    }

    func test_selectAction_pickerColor_showsPanelAndColorChangesUpdateModel() {
        load()
        controller.viewDidAppear()
        model.selectedColor = .red

        canvas.actionsRadioGroup.selectedItem.value = .pickerColor
        drainMainQueue()

        let panel = NSColorPanel.shared
        XCTAssertTrue(panel.isVisible)
        XCTAssertEqual(model.selectedAction, .pickerColor)
        XCTAssertTrue(panel.showsAlpha)
        XCTAssertEqual(panel.mode, .wheel)

        panel.color = .blue
        controller.perform(Selector(("colorDidChange:")), with: panel)
        XCTAssertEqual(model.selectedColor, .blue)

        // Selecting a shape closes the panel, and closing it reselects the current shape
        canvas.shapesRadioGroup.selectedItem.value = .line
        drainMainQueue()
        XCTAssertFalse(panel.isVisible)
        XCTAssertEqual(canvas.shapesRadioGroup.selectedItem.value, .line)
    }

    func test_selectAction_whilePanelVisible_closesPanel() {
        load()
        canvas.actionsRadioGroup.selectedItem.value = .pickerColor
        XCTAssertTrue(NSColorPanel.shared.isVisible)

        canvas.actionsRadioGroup.selectedItem.value = .none
        XCTAssertFalse(NSColorPanel.shared.isVisible)
    }

    func test_colorDidChange_panelHidden_isIgnored() {
        load()
        if NSColorPanel.shared.isVisible { NSColorPanel.shared.close() }
        model.selectedColor = .red
        NSColorPanel.shared.color = .blue
        controller.perform(Selector(("colorDidChange:")), with: NSColorPanel.shared)
        XCTAssertEqual(model.selectedColor, .red)
    }
}
