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

    override func viewDidLoad() {
        super.viewDidLoad()
        colorPanelObservation = colorPanel.observe(\.isVisible, changeHandler: { [weak self] pannel, _ in
            guard let self else { return }
            if !pannel.isVisible {
                self.canvas.shapesRadioGroup.select(self.model.selectedShape)
            }
        })
        ScreenDaemon.shared.currentScreen += weak(Function.screenChanged(to:))

        canvas.colorsRadioGroup.selectedItem += weak(Function.update(selectedColor:))
        canvas.shapesRadioGroup.selectedItem += weak(Function.update(selectedShape:))
        canvas.keyEquivalentHandler.action = weak(Function.performKeyEquivalent)

        model.drawings += canvas.weak(DrawingView.redraw(renderables:))
        model.colorKeyboardKeyHandler += canvas.weak(DrawingView.keyboard(selectedColor:))
        model.shapeKeyboardKeyHandler += canvas.weak(DrawingView.keyboard(selectedShape:))
        model.slashKeyboardKeyHandler += canvas.weak(DrawingView.keyboardPressedSlash)
        model.optionSlashKeyboardKeyHandler += canvas.weak(DrawingView.keyboardPressedOptionSlash)
        model.enableModification += canvas.weak(DrawingView.set(modified:))
        model.isTracking += canvas.weak(DrawingView.model(isTracking:))
        Screenshotter.shared.configureForScreenshotHandler += canvas.weak(DrawingView.configure(forScreenshot:))

        model.view = canvas

        NSTrackingArea.setup(in: canvas)
        model.prepare()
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
        model.mouseDragged(with: event)
        canvas.updateBrush(for: event)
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
    func update(selectedColor: NSColor) {
        model.selectedColor = selectedColor
    }

    @objc
    func colorDidChange(_ picker: NSColorPanel) {
        let selectedColor = picker.color
        model.selectedColor = selectedColor
        canvas.update(selectedColor: selectedColor)
    }

    func update(selectedShape: DrawingViewModel.Shape) {
        if selectedShape == .pickerColor {
            colorPanel.isVisible ? colorPanel.close() : showPickerColor()
            return
        }
        model.selectedShape = selectedShape
        guard isDidAppear else { return }
        switch selectedShape {
        case .text:
            canvas.displayTextBarView(true)
            canvas.displayScreenShotAreaView(false)
        case .screenshot:
            canvas.displayTextBarView(false)
            canvas.displayScreenShotAreaView(true)
        default:
            canvas.displayTextBarView(false)
            canvas.displayScreenShotAreaView(false)
        }
    }

    func showPickerColor() {
        colorPanel.color = model.selectedColor
        colorPanel.mode = .RGB
        colorPanel.showsAlpha = true
        colorPanel.hidesOnDeactivate = false
        colorPanel.isFloatingPanel = true
        colorPanel.setContentSize(.init(width: 216, height: 312))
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
