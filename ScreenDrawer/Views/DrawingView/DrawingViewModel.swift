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

/// The screen recorder as `DrawingViewModel` uses it, so tests can inject a fake instead of recording the screen.
protocol ScreenRecording: AnyObject {
    var isRecording: Watchable<Bool> { get }
    func record(rect: CGRect?, displayId: CGDirectDisplayID)
    func stop()
}

extension ScreenRecorder: ScreenRecording {}

/// The screenshot taker as `DrawingViewModel` uses it, so tests can inject a fake instead of capturing the screen.
protocol ScreenCapturing: AnyObject {
    func capture(screen: NSScreen, rect: CGRect?, completion: @escaping () -> Void)
    func captureToClipboard(screen: NSScreen, rect: CGRect?, completion: @escaping () -> Void)
}

extension Screenshotter: ScreenCapturing {}

final class DrawingViewModel: Watcher {
    enum Action {
        case none, editBrush, pickerColor, screenshot, setting, save, record
    }

    enum Shape {
        case arrow, line, rect, circle, text, highlighter, blur
    }

    /// The app-wide events the view model reacts to. Injectable so tests can send them without
    /// reaching every live view model (including the host app's, which would really capture the screen).
    struct Events {
        var saveRequested: Handler<Void> = NotificationCenter.saveButtonPressed
        var copyRequested: Handler<Void> = NotificationCenter.copyButtonPressed
        var recordRequested: Handler<Void> = NotificationCenter.recordButtonPressed
        var defaultColorChanged: Handler<Int> = NotificationCenter.defaultColorChanged
        var screenChanged: Handler<(old: NSScreen?, new: NSScreen?)> = ScreenDaemon.shared.screenChanged
    }

    let drawings: Watchable<[Renderable]> = .init([])
    let colorKeyboardKeyHandler: Handler<Int> = .init()
    let shapeKeyboardKeyHandler: Handler<Int> = .init()
    let slashKeyboardKeyHandler: Handler<Void> = .init()
    let optionSlashKeyboardKeyHandler: Handler<Void> = .init()
    let isTracking: Watchable<Bool> = .init(false)
    let enableModification: Watchable<Bool> = .init(true)
    /// Space is held: drags move drawings instead of drawing new ones
    var enableTranslation: Bool = false
    var selectedColor: NSColor = .white
    var selectedShape: Shape = .arrow
    var selectedAction: Action = .none
    var brushWidth: CGFloat = Constants.brushWidth
    var currentMouseLocation: CGPoint = .zero
    var undoManager: UndoManager
    var drawingTranslating: Watchable<Renderable?> = .init(nil)
    var drawingResizing: Watchable<Renderable?> = .init(nil)
    /// The drawing created by the current mouseDown, if any. Drags only extend this drawing.
    private var drawingInProgress: Renderable?
    private let cache: Cache<NSScreen, [Renderable]>
    weak var view: DrawingView?
    private let screenRecorder: ScreenRecording
    private let screenshotter: ScreenCapturing
    private let captureBackdrop: SystemScreenCapture.CaptureImage
    private let schedule: (TimeInterval, @escaping () -> Void) -> Void

    init(undoManager: UndoManager = .init(),
         cache: Cache<NSScreen, [Renderable]> = .init(),
         screenRecorder: ScreenRecording = ScreenRecorder.shared,
         screenshotter: ScreenCapturing = Screenshotter.shared,
         captureBackdrop: @escaping SystemScreenCapture.CaptureImage = SystemScreenCapture.captureBackdrop,
         schedule: @escaping (TimeInterval, @escaping () -> Void) -> Void = { DispatchQueue.main.asyncAfter(deadline: .now() + $0, execute: $1) },
         events: Events = Events()) {
        self.undoManager = undoManager
        self.cache = cache
        self.screenRecorder = screenRecorder
        self.screenshotter = screenshotter
        self.captureBackdrop = captureBackdrop
        self.schedule = schedule

        events.saveRequested += weak(Function.screenshotRequested)
        events.copyRequested += weak(Function.copyScreenshotRequested)
        events.recordRequested += weak(Function.recordScreenRequested)
        events.defaultColorChanged += weak(Function.colorPressed)
        events.screenChanged += weak(Function.screenChanged(screens:))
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

        // Pressing on a drawing draws over it; it is only grabbed while Space is held
        drawingTranslating.value = enableTranslation ? findDrawingToTranslate() : nil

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
            // Once grabbed, the drawing follows the mouse until it is released, however fast it moves
            drawingTranslating.translate(by: delta)
        } else if enableTranslation, let drawingInProgress = drawingInProgress {
            // Space held while drawing moves the drawing being made instead of extending it
            drawingInProgress.translate(by: delta)
        } else {
            // Add a waypoint to the new path
            drawingInProgress?.mouseMoved(to: currentMouseLocation)
            drawingInProgress?.isModified = enableModification.value
        }

        drawings.update()
    }

    func mouseUp(with event: NSEvent) {
        isTracking.value = false
        // If the last item was tiny, just undo drawing it.
        // This stops random clicks from appearing in the Undo stack
        if let count = drawingInProgress?.path.elementCount, count < 2 {
            undoManager.undo()
        } else {
            if let blur = drawingInProgress as? RenderableBlur {
                fillBackdrop(of: blur)
            }
            if let drawing = drawingInProgress {
                scheduleFadeOut(of: drawing)
            }
        }
        drawingInProgress = nil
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
        case KeyCodes.charH: shapePressed(5)
        case KeyCodes.charB: shapePressed(6)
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
        if let index = Persistence.defaultColorIndex.value ?? Persistence.lastSelectedColorIndex.value,
           Constants.colors.indices.contains(index) {
            colorPressed(index)
        }
        shapePressed(0)
    }
}

// MARK: - Private

extension DrawingViewModel {
    func colorPressed(_ index: Int) {
        Persistence.lastSelectedColorIndex.value = index
        colorKeyboardKeyHandler.send(index)
    }

    func shapePressed(_ index: Int) {
        shapeKeyboardKeyHandler.send(index)
    }

    func escapePressed() {
        view?.drawingDetectView.isHidden = true
        view?.drawingDetectView.areaFrame = .zero

        if drawings.value.isEmpty {
            clearUndoHistory()
        } else {
            // Clear the drawings
            clearDrawings()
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

    /// With fade-out ink on, `drawing` waits the chosen time, fades over about half a second, then goes away.
    /// Text is left alone (it is edited in place) and so is a blur, which exists to keep something hidden.
    private func scheduleFadeOut(of drawing: Renderable) {
        guard Persistence.fadeOutInk.value == true, !(drawing is RenderableText), !(drawing is RenderableBlur) else { return }
        schedule(TimeInterval(Persistence.preferredFadeOutSeconds)) { [weak self, weak drawing] in
            self?.fade(drawing, step: 1)
        }
    }

    private static let fadeSteps = 10
    private static let fadeStepDuration: TimeInterval = 0.05

    private func fade(_ drawing: Renderable?, step: Int) {
        // Cleared, undone or removed in the meantime: nothing left to fade
        guard let drawing = drawing, drawings.value.contains(where: { $0 === drawing }) else { return }

        if step > DrawingViewModel.fadeSteps {
            // Not an undoable action: the drawing just expires
            drawings.value.removeAll(where: { $0 === drawing })
            if drawing === drawingResizing.value {
                clearDrawingResizing()
            }
            return
        }

        drawing.opacity = 1 - CGFloat(step) / CGFloat(DrawingViewModel.fadeSteps)
        drawings.update()
        schedule(DrawingViewModel.fadeStepDuration) { [weak self, weak drawing] in
            self?.fade(drawing, step: step + 1)
        }
    }

    /// Captures the screen under `blur` (without Screen Draw's own windows), pixelates it and hands it to the drawing
    private func fillBackdrop(of blur: RenderableBlur) {
        guard let view = view, let window = view.window, let screen = window.screen,
              let identifier = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber else {
            blur.isUnavailable = true
            drawings.update()
            return
        }

        // Display coordinates: points from the display's top-left corner
        let onScreen = window.convertToScreen(view.convert(blur.path.bounds, to: nil))
        let area = CGRect(x: onScreen.minX - screen.frame.minX,
                          y: screen.frame.maxY - onScreen.maxY,
                          width: onScreen.width,
                          height: onScreen.height)

        captureBackdrop(CGDirectDisplayID(identifier.int32Value), area) { [weak self, weak blur] image in
            guard let blur = blur else { return }
            blur.snapshot = image.flatMap { Pixelator.pixelate($0, capturing: area.size) }
            // Never leave the area uncovered: without a picture it is hidden by a flat colour
            blur.isUnavailable = blur.snapshot == nil
            self?.drawings.update()
        }
    }

    /// The shapes that get a numbered badge when Auto Numbering is on
    private static let numberedShapes: [Shape] = [.arrow, .rect, .circle]

    /// Badges count up from 1 and start over once none are left (clear all, or undo back to nothing)
    var nextStepNumber: Int {
        (drawings.value.compactMap { $0.stepBadge?.number }.max() ?? 0) + 1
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
        case .highlighter:
            shape = RenderableLine(origin: point, isArrow: false, isHighlighter: true)
            shape?.fillColor = nil
            shape?.strokeColor = selectedColor.withAlphaComponent(RenderableLine.Metrics.highlighterAlpha)
            shape?.lineWidth = max(brushWidth * RenderableLine.Metrics.highlighterWidthFactor, RenderableLine.Metrics.highlighterMinWidth)
        case .blur:
            shape = RenderableBlur(origin: point)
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

        // Freehand pen and highlighter strokes mark text rather than steps; text is an editable field starting at the click,
        // and a blur hides things: a badge would only get in the way of those
        if let shape = shape, Persistence.autoNumberSteps.value == true, DrawingViewModel.numberedShapes.contains(selectedShape) {
            let badge = RenderableStep(center: point, number: nextStepNumber)
            badge.fillColor = selectedColor
            badge.strokeColor = selectedColor
            shape.stepBadge = badge
        }

        drawingInProgress = shape
        if let shape = shape {
            append(drawing: shape)
        }
    }
}

// MARK: - Bindings

extension DrawingViewModel {
    func onChangeRecording(_ isRecording: Bool) {
        view?.recordButton.isRecording = isRecording
    }

    func recordScreenRequested() {
        guard let screen = view?.window?.screen else { return }
        guard let identifier = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber else { return }
        let displayId = CGDirectDisplayID(identifier.int32Value)
        let areaRect: CGRect? = getAreaRectScreenShot(screen)

        if !screenRecorder.isRecording.value {
            view?.rememberSelectedArea()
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
        let areaFrame = drawingAreaView.captureFrame
        let convertY = screen.frame.height - areaFrame.origin.y - areaFrame.height + (NSApplication.shared.mainMenu?.menuBarHeight ?? 0)
        return .init(x: areaFrame.origin.x,
                     y: convertY,
                     width: areaFrame.width,
                     height: areaFrame.height)
    }

    func screenshotRequested() {
        guard let screen = view?.window?.screen else { return }
        let areaRect: CGRect? = getAreaRectScreenShot(screen)
        view?.rememberSelectedArea()
        view?.drawingDetectView.isHidden = true
        screenshotter.capture(screen: screen, rect: areaRect) { [weak self] in
            guard let self = self else { return }
            self.clearDrawings()
            self.view?.drawingDetectView.areaFrame = .zero
            self.shapePressed(0)
        }
    }

    func copyScreenshotRequested() {
        guard let view = view, let screen = view.window?.screen else { return }
        let areaRect: CGRect? = getAreaRectScreenShot(screen)
        view.rememberSelectedArea()
        // Copying keeps the drawings and the selection: hide the selection overlay only while capturing
        let wasAreaHidden = view.drawingDetectView.isHidden
        view.drawingDetectView.isHidden = true
        screenshotter.captureToClipboard(screen: screen, rect: areaRect) { [weak self] in
            self?.view?.drawingDetectView.isHidden = wasAreaHidden
        }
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
