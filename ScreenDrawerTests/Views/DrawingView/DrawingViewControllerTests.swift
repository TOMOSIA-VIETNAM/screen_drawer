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
        controller.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 300, y: 100)))
        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 321, y: 123)))
        assertEqual(model.currentMouseLocation, CGPoint(x: 321, y: 123))
    }

    func test_mouseDragged_withoutMouseDown_isIgnored() {
        load()
        canvas.drawingDetectView.isHidden = true
        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 321, y: 123)))
        assertEqual(model.currentMouseLocation, .zero)
    }

    /// Shows the saved area at (200, 200) in drawing mode (a shape tool selected) and returns a point inside it.
    private func showAreaForDrawing() -> CGPoint {
        Persistence.lastSelectedArea.value = NSStringFromRect(CGRect(x: 200, y: 200, width: 300, height: 200))
        load()
        XCTAssertTrue(canvas.restoreLastSelectedArea())
        canvas.drawInSelectedArea()
        canvas.layoutSubtreeIfNeeded()
        return windowPoint(centerOf: canvas.drawingDetectView.areaView)
    }

    /// Sends a mouse event through the window, so hit-testing, gesture recognizers and the responder chain run as in the app
    private func send(_ type: NSEvent.EventType, at point: CGPoint) {
        let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                       windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        window.sendEvent(event)
        // Let the bindings' main-queue blocks run between events, as they do in the app
        RunLoop.current.run(until: Date().addingTimeInterval(0.02))
    }

    func test_dragThroughWindow_insideArea_drawsEveryShape() {
        let inside = showAreaForDrawing()
        window.orderFrontRegardless()   // an off-screen window is never sent the events
        controller.viewDidAppear()
        drainMainQueue()
        XCTAssertFalse(canvas.drawingDetectView.isEditing)

        // Each shape starts on empty canvas: pressing on an existing drawing moves it instead
        let shapes: [DrawingViewModel.Shape] = [.line, .arrow, .rect, .circle]
        for (index, shape) in shapes.enumerated() {
            model.selectedShape = shape
            let before = model.drawings.value.count
            let start = inside.offset(x: -120, y: CGFloat(index) * 40 - 80)
            send(.leftMouseDown, at: start)
            send(.leftMouseDragged, at: start.offset(x: 15, y: 5))
            send(.leftMouseDragged, at: start.offset(x: 30, y: 10))
            send(.leftMouseUp, at: start.offset(x: 30, y: 10))
            XCTAssertEqual(model.drawings.value.count, before + 1, "\(shape) drawn")
        }
    }

    func test_showingAppAgain_keepsDrawingInsideArea() {
        let inside = showAreaForDrawing()
        window.orderFrontRegardless()
        controller.viewDidAppear()
        drainMainQueue()

        NotificationCenter.selectScreenDrawNotification.send()   // ⌥⇥ or the status menu
        drainMainQueue()

        XCTAssertFalse(canvas.drawingDetectView.isEditing, "showing the app must not switch the area to move/resize")
        model.selectedShape = .line
        send(.leftMouseDown, at: inside)
        send(.leftMouseDragged, at: inside.offset(x: 40, y: 20))
        send(.leftMouseUp, at: inside.offset(x: 40, y: 20))
        XCTAssertEqual(model.drawings.value.count, 1)
    }

    func test_mouseDown_areaShown_outsideArea_doesNotDraw() {
        _ = showAreaForDrawing()
        model.selectedShape = .rect

        controller.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5)))
        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 40, y: 40)))
        controller.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 40, y: 40)))

        XCTAssertTrue(model.drawings.value.isEmpty)
        assertEqual(model.currentMouseLocation, .zero)
    }

    func test_mouseDrag_startedInsideArea_keepsDrawingWhenLeavingIt() {
        let inside = showAreaForDrawing()
        XCTAssertFalse(canvas.drawingDetectView.isEditing, "a shape tool is selected: drags draw")

        controller.mouseDown(with: makeDMouseEvent(at: inside))
        XCTAssertTrue(model.isTracking.value)
        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 5, y: 5)))
        assertEqual(model.currentMouseLocation, CGPoint(x: 5, y: 5))

        controller.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 5, y: 5)))
        XCTAssertFalse(model.isTracking.value)
    }

    func test_mouseDrag_whileEditingArea_movesItWithoutDrawing() {
        let inside = showAreaForDrawing()
        canvas.drawingDetectView.disableGesture(false)
        XCTAssertTrue(canvas.drawingDetectView.isEditing)

        controller.mouseDown(with: makeDMouseEvent(at: inside))
        controller.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: inside.offset(x: 20, y: 20)))

        XCTAssertFalse(model.isTracking.value)
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_mouseMoved_insideArea_showsBrushOnlyWhenDrawing() {
        let inside = showAreaForDrawing()
        XCTAssertTrue(canvas.hitTest(inside) === canvas.drawingDetectView.areaView)

        controller.mouseMoved(with: makeDMouseEvent(.mouseMoved, at: inside))
        assertEqual(model.currentMouseLocation, inside)

        canvas.drawingDetectView.disableGesture(false)
        controller.mouseMoved(with: makeDMouseEvent(.mouseMoved, at: inside.offset(x: 10, y: 0)))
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

    func test_selectAction_screenshot_withSavedArea_restoresItReadyToDraw() {
        Persistence.lastSelectedArea.value = NSStringFromRect(CGRect(x: 100, y: 100, width: 200, height: 150))
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()
        XCTAssertFalse(canvas.drawingDetectView.isHidden)
        XCTAssertTrue(canvas.areaDrawingView.superview == nil || canvas.areaDrawingView.isHidden)
        assertEqual(canvas.drawingDetectView.selectionFrame, CGRect(x: 100, y: 100, width: 200, height: 150))
        XCTAssertFalse(canvas.drawingDetectView.isEditing, "back to the shape tool")
        XCTAssertEqual(model.selectedAction, DrawingViewModel.Action.none)
    }

    func test_selectAction_screenshot_whileAreaShown_keepsItAndEditsIt() {
        Persistence.lastSelectedArea.value = NSStringFromRect(CGRect(x: 100, y: 100, width: 200, height: 150))
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()
        // Moved since it was saved: selecting the action again must not bring back another area
        canvas.drawingDetectView.restore(selectionFrame: CGRect(x: 300, y: 200, width: 200, height: 150))

        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()

        XCTAssertFalse(canvas.drawingDetectView.isHidden)
        XCTAssertTrue(canvas.areaDrawingView.superview == nil || canvas.areaDrawingView.isHidden, "no new area is asked for")
        assertEqual(canvas.drawingDetectView.selectionFrame, CGRect(x: 300, y: 200, width: 200, height: 150))
        XCTAssertTrue(canvas.drawingDetectView.isEditing)
    }

    func test_selectAction_screenshotWithOption_asksForNewAreaEvenWhenOneIsShown() {
        Persistence.lastSelectedArea.value = NSStringFromRect(CGRect(x: 100, y: 100, width: 200, height: 150))
        load()
        controller.viewDidAppear()
        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()
        XCTAssertFalse(canvas.drawingDetectView.isHidden)

        controller.isOptionPressed = { true }
        canvas.actionsRadioGroup.selectedItem.value = .screenshot
        drainMainQueue()

        XCTAssertTrue(canvas.drawingDetectView.isHidden)
        XCTAssertFalse(canvas.areaDrawingView.isHidden)
    }

    func test_selectAction_otherActionWithOption_doesNotAskForArea() {
        load()
        controller.viewDidAppear()
        controller.isOptionPressed = { true }
        canvas.actionsRadioGroup.selectedItem.value = .editBrush
        drainMainQueue()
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
