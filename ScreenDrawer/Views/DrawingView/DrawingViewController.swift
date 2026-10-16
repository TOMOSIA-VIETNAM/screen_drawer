//
//  ViewController.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class DrawingViewController: NSViewController, Watcher {
    private let model = DrawingViewModel()
    private var isDidAppear = false
    private var colorPanel: NSColorPanel { NSColorPanel.shared }
    private var colorPanelObservation: NSKeyValueObservation?

    var canvas: DrawingView {
        view as! DrawingView
    }

    var menuSplitVC: MenuSplitViewController?

    override func viewDidLoad() {
        super.viewDidLoad()

        ScreenDaemon.shared.currentScreen += weak(Function.screenChanged(to:))
        observeVisibleColorPanel()
        setupMenu()
        canvas.colorsRadioGroup.selectedItem += weak(Function.update(selectedColor:))
        canvas.shapesRadioGroup.selectedItem += weak(Function.update(selectedShape:))
        canvas.actionsRadioGroup.selectedItem += weak(Function.selectAction(action:))
        canvas.fontListView.selectedItem += weak(Function.update(selectFont:))
        canvas.sizeListView.selectedItem += weak(Function.update(selectSize:))
        canvas.textBarView.textAlignmentRadioGroup.selectedItem += weak(Function.update(selectTextAlignment:))
        canvas.keyEquivalentHandler.action = weak(Function.performKeyEquivalent)
        canvas.sliderBrushView.onchangedValue += weak(Function.update(brushWidth:))
        model.drawings += canvas.weak(DrawingView.redraw(renderables:))
        model.colorKeyboardKeyHandler += canvas.weak(DrawingView.keyboard(selectedColor:))
        model.shapeKeyboardKeyHandler += canvas.weak(DrawingView.keyboard(selectedShape:))
        model.slashKeyboardKeyHandler += canvas.weak(DrawingView.keyboardPressedSlash)
        model.optionSlashKeyboardKeyHandler += canvas.weak(DrawingView.keyboardPressedOptionSlash)
        model.enableModification += canvas.weak(DrawingView.set(modified:))
        model.isTracking += canvas.weak(DrawingView.model(isTracking:))
        model.isTracking += canvas.weak(DrawingView.model(isDrawing:))
        Screenshotter.shared.configureForScreenshotHandler += canvas.weak(DrawingView.configure(forScreenshot:))

        model.view = canvas

        NSTrackingArea.setup(in: canvas)
        model.prepare()
    }

    private func setupMenu() {
        if let vc: MenuSplitViewController = storyboard?.instantiateController(withIdentifier: "menuSplitVC") as? MenuSplitViewController {
            menuSplitVC = vc
            addChild(vc)
            canvas.splitMenuView = vc.view
            vc.closeRequested += canvas.weak(DrawingView.closeSplitMenuView)
        }
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        isDidAppear = true
        guard let undoManager = undoManager else { die() }
        model.undoManager = undoManager
    }

    func screenChanged(to screen: NSScreen?) {
        guard let screen = screen else { return }
        view.window?.setFrame(screen.frame, display: true)
    }

    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        model.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        super.mouseDragged(with: event)
        let topView = canvas.hitTest(event.locationInWindow)
        if canvas.drawingDetectView.isHidden {
            model.mouseDragged(with: event)
            canvas.updateBrush(for: event)
        } else if topView == canvas.drawingDetectView.areaView {
            model.mouseDragged(with: event)
            canvas.updateBrush(for: event)
        }
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        let topView = canvas.hitTest(event.locationInWindow)
        if topView is DrawingView {
            canvas.model(isTracking: false)
            model.mouseMoved(with: event)
            canvas.updateBrush(for: event)
        } else {
            canvas.model(isTracking: true)
        }
    }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        model.mouseUp(with: event)
    }

    override func keyDown(with event: NSEvent) {
        super.keyDown(with: event)
        model.keyDown(with: event)
    }

    override func keyUp(with event: NSEvent) {
        super.keyUp(with: event)
        model.keyUp(with: event)
    }

    override func flagsChanged(with event: NSEvent) {
        super.flagsChanged(with: event)
        model.flagsChanged(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        model.canHandle(key: event.keyCode)
    }
}

// MARK: - Bindings

private extension DrawingViewController {
    func update(brushWidth: CGFloat) {
        model.brushWidth = brushWidth
    }

    func update(selectedColor: NSColor) {
        model.selectedColor = selectedColor
    }

    @objc
    func colorDidChange(_ picker: NSColorPanel) {
        if !colorPanel.isVisible { return }
        let selectedColor = picker.color
        model.selectedColor = selectedColor
        canvas.update(selectedColor: selectedColor)
        canvas.resetStateColorGroup(colorSelected: selectedColor)
    }

    func update(selectedShape: DrawingViewModel.Shape) {
        if colorPanel.isVisible { colorPanel.close() }
        model.selectedShape = selectedShape
        model.selectedAction = .none
        canvas.actionsRadioGroup.deselectAll(item: .none)
        guard isDidAppear else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.canvas.displayTextBarView(false)
            self.canvas.displaySliderBrushView(false)
            self.canvas.displaySplitMenuView(false)
            self.canvas.displayAreaDrawingView(false)
            self.model.enableModification.value = selectedShape == .arrow
        }
    }

    func selectAction(action: DrawingViewModel.Action) {
        if colorPanel.isVisible { colorPanel.close() }
        if action == .pickerColor {
            showPickerColor()
        }
        model.selectedAction = action
        guard isDidAppear else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.canvas.displayTextBarView(false)
            self.canvas.displaySliderBrushView(action == .editBrush)
            self.canvas.displaySplitMenuView(action == .setting)
            self.canvas.hideRecommendColor(action == .setting || action == .pickerColor)
            if action != .screenshot || !self.canvas.restoreLastSelectedArea() {
                self.canvas.displayAreaDrawingView(action == .screenshot)
            }
            if action == .screenshot {
                self.canvas.showScreenDraw()
            }
        }
    }

    func observeVisibleColorPanel() {
        colorPanelObservation = colorPanel.observe(\.isVisible, changeHandler: { [weak self] pannel, _ in
            guard let self = self else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                if !pannel.isVisible { self.model.view?.shapesRadioGroup.select(self.model.selectedShape) }
            }
        })
    }

    func update(selectFont: FontFamily) {
        canvas.textBarView.font = selectFont
        canvas.renderableTextFocus?.font = selectFont
    }

    func update(selectSize: Int) {
        canvas.textBarView.size = selectSize
        canvas.renderableTextFocus?.size = selectSize
    }

    func update(selectTextAlignment: TextAlignment) {
        canvas.renderableTextFocus?.textAlign = selectTextAlignment
    }

    func showPickerColor() {
        let height = canvas.getHeightMenuView() - 50
        colorPanel.color = model.selectedColor
        colorPanel.mode = .wheel
        colorPanel.showsAlpha = true
        colorPanel.hidesOnDeactivate = false
        colorPanel.isFloatingPanel = true
        colorPanel.styleMask.remove(.miniaturizable)
        colorPanel.styleMask.remove(.resizable)
        colorPanel.styleMask.remove(.fullScreen)
        colorPanel.setContentSize(.init(width: height * 0.7, height: height))

        if let appTitle = Bundle.main.infoDictionary?["CFBundleName"] as? String {
            colorPanel.title = appTitle
        }
        colorPanel.isMovableByWindowBackground = true
        colorPanel.becomesKeyOnlyIfNeeded = false
        colorPanel.setTarget(self)
        colorPanel.setAction(#selector(colorDidChange(_:)))
        colorPanel.styleMask.formUnion(.miniaturizable)
        colorPanel.makeKeyAndOrderFront(self)
    }
}
