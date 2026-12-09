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

final class DrawingViewController: NSViewController, Watcher {
    let model = DrawingViewModel()
    private var isDidAppear = false
    /// Whether ⌥ is held when the area action is chosen (it then asks for a new area); replaceable in tests
    var isOptionPressed: () -> Bool = { NSEvent.modifierFlags.contains(.option) }
    /// Whether the current mouse drag started where drawing is allowed; the whole drag then draws
    private var isDrawingStroke = false
    private var colorPanel: NSColorPanel { NSColorPanel.shared }
    private var colorPanelObservation: NSKeyValueObservation?

    var canvas: DrawingView {
        view as! DrawingView
    }

    var menuSplitVC: MenuSplitViewController?

    /// Tells the canvas to hide its chrome while a screenshot is taken. Replaceable before the view
    /// loads, so tests do not have to send the app-wide handler.
    var configureForScreenshotHandler: Handler<Bool> = Screenshotter.shared.configureForScreenshotHandler

    override func viewDidLoad() {
        super.viewDidLoad()

        ScreenDaemon.shared.currentScreen += weak(Function.screenChanged(to:))
        observeVisibleColorPanel()
        setupMenu()
        canvas.colorsRadioGroup.selectedItem += weak(Function.update(selectedColor:))
        canvas.shapesRadioGroup.selectedItem += weak(Function.update(selectedShape:))
        canvas.actionsRadioGroup.selectedItem += weak(Function.selectAction(action:))
        canvas.keyEquivalentHandler.action = weak(Function.performKeyEquivalent)
        canvas.sliderBrushView.onchangedValue += weak(Function.update(brushWidth:))
        model.drawings += canvas.weak(DrawingView.redraw(renderables:))
        model.colorKeyboardKeyHandler += canvas.weak(DrawingView.keyboard(selectedColor:))
        model.shapeKeyboardKeyHandler += canvas.weak(DrawingView.keyboard(selectedShape:))
        model.slashKeyboardKeyHandler += canvas.weak(DrawingView.keyboardPressedSlash)
        model.optionSlashKeyboardKeyHandler += canvas.weak(DrawingView.keyboardPressedOptionSlash)
        model.enableModification += canvas.weak(DrawingView.set(modified:))
        model.isTracking += canvas.weak(DrawingView.model(isTracking:))
        configureForScreenshotHandler += canvas.weak(DrawingView.configure(forScreenshot:))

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

    /// Drawing is limited to the selected area while one is shown, and paused while that area is moved or resized
    private func canDraw(at windowPoint: NSPoint) -> Bool {
        let area = canvas.drawingDetectView
        return area.isHidden || (!area.isEditing && area.areaContains(windowPoint: windowPoint))
    }

    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        isDrawingStroke = canDraw(at: event.locationInWindow)
        guard isDrawingStroke else { return }
        model.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        super.mouseDragged(with: event)
        guard isDrawingStroke else { return }
        model.mouseDragged(with: event)
        canvas.updateBrush(for: event)
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        let topView = canvas.hitTest(event.locationInWindow)
        let area = canvas.drawingDetectView
        let isOverArea = topView?.isDescendant(of: area) == true && area.areaContains(windowPoint: event.locationInWindow)
        if topView is DrawingView || (isOverArea && !area.isEditing) {
            canvas.model(isTracking: false)
            model.mouseMoved(with: event)
            canvas.updateBrush(for: event)
        } else {
            canvas.model(isTracking: true)
        }
    }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        guard isDrawingStroke else { return }
        isDrawingStroke = false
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
            self.canvas.displaySliderBrushView(false)
            self.canvas.displaySplitMenuView(false)
            self.canvas.displayAreaDrawingView(false)
            self.model.enableModification.value = selectedShape == .arrow || selectedShape == .highlighter
        }
    }

    func selectAction(action: DrawingViewModel.Action) {
        if colorPanel.isVisible { colorPanel.close() }
        if action == .pickerColor {
            showPickerColor()
        }
        model.selectedAction = action
        guard isDidAppear else { return }
        // Read now: by the time the block below runs the key may be released
        let wantsNewArea = action == .screenshot && isOptionPressed()
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.canvas.displaySliderBrushView(action == .editBrush)
            self.canvas.displaySplitMenuView(action == .setting)
            self.canvas.hideRecommendColor(action == .setting || action == .pickerColor)
            guard action == .screenshot else {
                self.canvas.displayAreaDrawingView(false)
                return
            }
            if wantsNewArea {
                self.canvas.drawingDetectView.isHidden = true
                self.canvas.displayAreaDrawingView(true)
                self.canvas.showScreenDraw()
            } else if !self.canvas.drawingDetectView.isHidden {
                // An area is already shown: the action now moves and resizes it instead of asking for a new one
                self.canvas.displayAreaDrawingView(false)
                self.canvas.showScreenDraw()
                self.canvas.editSelectedArea()
            } else if self.canvas.restoreLastSelectedArea() {
                self.canvas.showScreenDraw()
                self.canvas.drawInSelectedArea()
            } else {
                self.canvas.displayAreaDrawingView(true)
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
