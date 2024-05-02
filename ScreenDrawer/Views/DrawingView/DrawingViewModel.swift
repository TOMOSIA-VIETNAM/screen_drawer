//
//  DrawingViewModel.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class DrawingViewModel: Watcher {
    enum Action {
        case none, editBrush, pickerColor, screenshot, setting, save, record
    }

    enum Shape {
        case arrow, line, rect, circle, text
    }

    let drawings: Watchable<[Renderable]> = .init([])
    let colorKeyboardKeyHandler: Handler<Int> = .init()
    let shapeKeyboardKeyHandler: Handler<Int> = .init()
    let slashKeyboardKeyHandler: Handler<Void> = .init()
    let optionSlashKeyboardKeyHandler: Handler<Void> = .init()
    let isTracking: Watchable<Bool> = .init(false)
    let enableModification: Watchable<Bool> = .init(true)
    var enableTranslation: Bool = false
    var selectedColor: NSColor = .white
    var selectedShape: Shape = .arrow
    var selectedAction: Action = .none
    var brushWidth: CGFloat = Constants.brushWidth
    var currentMouseLocation: CGPoint = .zero
    var undoManager: UndoManager
    var drawingTranslating: Watchable<Renderable?> = .init(nil)
    var drawingResizing: Watchable<Renderable?> = .init(nil)
    private let cache: Cache<NSScreen, [Renderable]>
    weak var view: DrawingView?
    private let screenRecorder = ScreenRecorder()

    init(undoManager: UndoManager = .init(), cache: Cache<NSScreen, [Renderable]> = .init()) {
        self.undoManager = undoManager
        self.cache = cache

        NotificationCenter.saveButtonPressed += weak(Function.screenshotRequested)
        NotificationCenter.copyButtonPressed += weak(Function.copyScreenshotRequested)
        NotificationCenter.recordButtonPressed += weak(Function.recordScreenRequested)
        ScreenDaemon.shared.screenChanged += weak(Function.screenChanged(screens:))
        screenRecorder.isRecording += weak(Function.onChangeRecording(_:))
    }

    func mouseDown(with event: NSEvent) {
        guard let view = view else { return }
        currentMouseLocation = view.convert(event.locationInWindow, from: nil)
        isTracking.value = true

        if event.clickCount == 2 {
            handleDoubleClick()
            return
        }

        if drawingResizing.value != nil {
            drawingResizing.value?.hiddenResizeView(true)
            drawingResizing.value = nil
            return
        }

        drawingTranslating.value = findDrawingToTranslate()

        if drawingTranslating.value == nil {
            createNewPath(startingAt: currentMouseLocation)
        }
    }

    private func handleDoubleClick() {
        let drawingResize = findDrawingToTranslate()
        if drawingResize is RenderableRect || drawingResize is RenderableCircle {
            drawingResizing.value = drawingResize
            drawingResizing.value?.hiddenResizeView(false)
        }
    }

    private func findDrawingToTranslate() -> Renderable? {
        return drawings.value.first {
            $0.intersects(point: currentMouseLocation)
        }
    }

    func mouseDragged(with event: NSEvent) {
        guard let view = view else { return }
        let previousLocation = currentMouseLocation
        currentMouseLocation = view.convert(event.locationInWindow, from: nil)
        guard isTracking.value else { return }

        let delta = CGPoint(x: currentMouseLocation.x - previousLocation.x, y: currentMouseLocation.y - previousLocation.y)

        if let drawingTranslating = drawingTranslating.value {
//            if drawingTranslating.intersects(point: currentMouseLocation) {
            drawingTranslating.translate(by: delta)
//            }
        } else {
            // Add a waypoint to the new path
            drawings.value.last?.mouseMoved(to: currentMouseLocation)
            drawings.value.last?.isModified = enableModification.value
        }

        drawings.update()
    }

    func mouseUp(with event: NSEvent) {
        isTracking.value = false
        // If the last item was tiny, just undo drawing it.
        // This stops random clicks from appearing in the Undo stack
        if let count = drawings.value.last?.path.elementCount, count < 2 {
            undoManager.undo()
        }
    }

    func mouseMoved(with event: NSEvent) {
        guard let view = view else { return }
        currentMouseLocation = view.convert(event.locationInWindow, from: nil)
    }

    func keyDown(with event: NSEvent) {
        guard !event.isARepeat else { return }
        switch Int(event.keyCode) {
        case KeyCodes.color1: colorPressed(0)
        case KeyCodes.color2: colorPressed(1)
        case KeyCodes.color3: colorPressed(2)
        case KeyCodes.color4: colorPressed(3)
        case KeyCodes.color5: colorPressed(4)
        case KeyCodes.charL: shapePressed(1)
        case KeyCodes.charA: shapePressed(0)
        case KeyCodes.charR: shapePressed(2)
        case KeyCodes.charC: shapePressed(3)
        case KeyCodes.charT: shapePressed(4)
        case KeyCodes.escape: escapePressed()
        case KeyCodes.backspace: backspacePressed()
        case KeyCodes.space: spacePressed(isPressed: true)
        case KeyCodes.slash where event.modifierFlags.contains(.option): optionSlashKeyboardKeyHandler.send(())
        case KeyCodes.slash: slashKeyboardKeyHandler.send(())
        default: break
        }
    }

    func keyUp(with event: NSEvent) {
        switch Int(event.keyCode) {
        case KeyCodes.space: spacePressed(isPressed: false)
        default: break
        }
    }

    func flagsChanged(with event: NSEvent) {
    }

    func canHandle(key code: UInt16) -> Bool {
        return KeyCodes.allCases.contains(Int(code))
    }

    func prepare() {
        // Restore the state of the app to last launch
        if let oldValue = Persistence.lastSelectedColorIndex.value {
            colorPressed(oldValue)
        }
        shapePressed(0)
    }
}

// MARK: - Private

private extension DrawingViewModel {
    func colorPressed(_ index: Int) {
        Persistence.lastSelectedColorIndex.value = index
        colorKeyboardKeyHandler.send(index)
    }

    func shapePressed(_ index: Int) {
        shapeKeyboardKeyHandler.send(index)
    }

    func escapePressed() {
        if selectedAction == .screenshot {
            guard let view = view else { return }
            if !view.areaDrawingView.isHidden {
                view.displayAreaDrawingView(false)
                return
            }

            if !view.drawingDetectView.isHidden {
                view.drawingDetectView.isHidden = true
                view.drawingDetectView.areaFrame = .zero
            }
        } else {
            if drawings.value.isEmpty {
                clearUndoHistory()
            } else {
                // Clear the drawings
                clearDrawings()
            }
        }
    }

    func backspacePressed() {
        if let drawing = drawings.value.last {
            remove(drawing: drawing)
        }
    }

    func removeWhenClickOut() {
        for drawing in drawings.value {
            guard drawing.intersects(point: currentMouseLocation) else { continue }
            remove(drawing: drawing)
        }
    }

    func spacePressed(isPressed: Bool) {
        enableTranslation = isPressed
    }

    func createNewPath(startingAt point: CGPoint) {
        var shape: Renderable?

        switch selectedShape {
        case .line:
            shape = RenderableLine(origin: point, isArrow: false)
            shape?.fillColor = selectedColor
            shape?.strokeColor = selectedColor
            shape?.lineWidth = brushWidth
        case .arrow:
            shape = RenderableLine(origin: point, isArrow: true)
            shape?.fillColor = selectedColor
            shape?.strokeColor = selectedColor
            shape?.lineWidth = brushWidth
        case .rect:
            shape = RenderableRect(origin: point)
            shape?.strokeColor = selectedColor
            shape?.fillColor = selectedColor.withAlphaComponent(0.2)
            shape?.lineWidth = 1
        case .circle:
            shape = RenderableCircle(center: point)
            shape?.strokeColor = selectedColor
            shape?.fillColor = nil
            shape?.lineWidth = 1
        case .text:
            if view?.isEditingText == false {
                shape = RenderableText(origin: point)
                shape?.strokeColor = selectedColor
            }
        }

        if let shape = shape {
            append(drawing: shape)
        }
    }
}

// MARK: - Bindings

private extension DrawingViewModel {
    func onChangeRecording(_ isRecording: Bool) {
        view?.recordButton.imageView.image = isRecording ? Image.Shape.stopRecord : Image.Shape.record
    }

    func recordScreenRequested() {
        guard let screen = view?.window?.screen else { return }
        guard let identifier = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber else { return }
        let displayId = CGDirectDisplayID(identifier.int32Value)
        let areaRect: CGRect? = getAreaRectScreenShot(screen)?.flippedWitoutMenuScreenBounds

        if !screenRecorder.isRecording.value {
            DispatchQueue.global(qos: .default).async { [weak self] in
                guard let self = self else { return }
                self.screenRecorder.record(rect: areaRect, displayId: displayId)
            }
        } else {
            screenRecorder.stop()
            view?.drawingDetectView.areaFrame = .zero
            view?.drawingDetectView.isHidden = true
            clearDrawings()
        }
    }

    func getAreaRectScreenShot(_ screen: NSScreen) -> CGRect? {
        guard let drawingAreaView = view?.drawingDetectView,
              drawingAreaView.areaFrame.width > 0 else {
            return nil
        }
        let areaFrame = drawingAreaView.areaView.frame
        let convertY = screen.frame.height - areaFrame.origin.y - areaFrame.height + (NSApplication.shared.mainMenu?.menuBarHeight ?? 0)
        return .init(x: areaFrame.origin.x,
                     y: convertY,
                     width: areaFrame.width,
                     height: areaFrame.height)
    }

    func screenshotRequested() {
        guard let screen = view?.window?.screen else { return }
        let areaRect: CGRect? = getAreaRectScreenShot(screen)
        view?.drawingDetectView.isHidden = true
        Screenshotter.shared.capture(screen: screen, rect: areaRect) { [weak self] in
            guard let self = self else { return }
            self.clearDrawings()
            self.view?.drawingDetectView.areaFrame = .zero
            self.shapePressed(0)
        }
        /// Reset flag after saved
        view?.isShowBrushAgain = false
    }

    func copyScreenshotRequested() {
        guard let screen = view?.window?.screen else { return }
        Screenshotter.shared.captureToClipboard(screen: screen)
    }

    func screenChanged(screens: (old: NSScreen?, new: NSScreen?)) {
        if let screen = screens.old {
            cache[screen] = drawings.value
        }

        if let screen = screens.new {
            drawings.value = cache[screen] ?? []

            // At this stage we kind of shot ourselves in the foot by using just one window
            // The undo history gets confused when we swap out the drawing array when moving between screens
            // For now, just clear it.
            clearUndoHistory()
        }
    }
}

// MARK: - Drawing Actions & Undo / Redo

extension DrawingViewModel {
    func append(drawing: Renderable) {
        drawings.value.append(drawing)

        undoManager.registerUndo(withTarget: self) { (self) in
            self.remove(drawing: drawing)
        }

        undoManager.setActionName(Copy("drawing.undo.drawAction", drawing.actionName, screenName))
    }

    func remove(drawing: Renderable) {
        if let renderText = drawing as? RenderableText {
            renderText.removeFromSuperview()
        }
        drawings.value.removeAll(where: { $0 === drawing })

        if drawing == drawingResizing.value {
            clearDrawingResizing()
        }

        undoManager.registerUndo(withTarget: self) { (self) in
            self.append(drawing: drawing)
        }

        undoManager.setActionName(Copy("drawing.undo.drawAction", drawing.actionName, screenName))
    }

    func clearDrawings() {
        let backup = drawings.value
        drawings.value.compactMap { $0 as? RenderableText }.forEach { $0.removeFromSuperview() }
        drawings.value = []
        clearDrawingResizing()
        undoManager.registerUndo(withTarget: self) { (self) in
            self.restore(drawings: backup)
        }

        undoManager.setActionName(Copy("drawing.undo.clearAction", screenName))
    }

    func restore(drawings: [Renderable]) {
        self.drawings.value = drawings

        undoManager.registerUndo(withTarget: self) { (self) in
            self.clearDrawings()
        }

        undoManager.setActionName(Copy("drawing.undo.clearAction", screenName))
    }

    func clearUndoHistory() {
        undoManager.removeAllActions(withTarget: self)
    }

    var screenName: String {
        view?.window?.screen?.displayName ?? Copy("error.unknownScreenName")
    }
}

extension DrawingViewModel {
    func clearDrawingResizing() {
        drawingResizing.value?.removeFromSuperview()
        drawingResizing.value = nil
    }
}
