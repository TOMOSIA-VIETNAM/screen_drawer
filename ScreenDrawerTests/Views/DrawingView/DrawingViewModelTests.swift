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

final class DrawingViewModelTests: XCTestCase {
    private var sandbox: PersistenceSandbox!
    private var undo: UndoManager!
    private var recorder: DFakeScreenRecorder!
    private var shooter: DFakeScreenshotter!
    private var model: DrawingViewModel!
    private var controller: DrawingViewController!
    private var window: NSWindow?
    private var events: DrawingViewModel.Events!

    private var canvas: DrawingView { controller.canvas }

    /// What the model asked the (fake) screen capture for, and the picture it gets back
    private var backdropRequests: [(display: CGDirectDisplayID, rect: CGRect?)] = []
    private var backdropImage: CGImage?
    /// Work the model asked to run later, in order; tests run it by hand
    private var scheduled: [(delay: TimeInterval, work: () -> Void)] = []

    private func runScheduled() {
        let next = scheduled.removeFirst()
        next.work()
    }

    override func setUp() {
        super.setUp()
        sandbox = PersistenceSandbox(keys: dDrawingPersistenceKeys)
        undo = UndoManager()
        undo.groupsByEvent = false
        recorder = DFakeScreenRecorder()
        shooter = DFakeScreenshotter()
        events = DrawingViewModel.Events(saveRequested: .init(), copyRequested: .init(), recordRequested: .init(),
                                         defaultColorChanged: .init(), screenChanged: .init())
        backdropRequests = []
        scheduled = []
        backdropImage = nil
        model = DrawingViewModel(undoManager: undo, cache: Cache(), screenRecorder: recorder,
                                 screenshotter: shooter,
                                 captureBackdrop: { [unowned self] display, rect, completion in
                                     self.backdropRequests.append((display, rect))
                                     completion(self.backdropImage)
                                 },
                                 schedule: { [unowned self] delay, work in self.scheduled.append((delay, work)) },
                                 events: events)
        controller = makeDDrawingController()
    }

    override func tearDown() {
        window?.close()
        window = nil
        model = nil
        controller = nil
        sandbox.restore()
        super.tearDown()
    }

    // MARK: - Helpers

    /// Runs `body` inside one undo group (the manager does not group by event in tests).
    private func step(_ body: () -> Void) {
        undo.beginUndoGrouping()
        body()
        undo.endUndoGrouping()
    }

    private func attachView() {
        model.view = canvas
    }

    /// Hosts the canvas in a window lying on a real screen, so `view.window.screen` is set.
    private func attachViewOnScreen() throws -> NSScreen {
        let screen = try requireDScreen()
        window = makeDWindow(for: controller, frame: screen.frame)
        model.view = canvas
        guard let windowScreen = canvas.window?.screen else { throw XCTSkip("Window is not on a screen") }
        return windowScreen
    }

    @discardableResult
    private func draw(_ shape: DrawingViewModel.Shape, from start: CGPoint, to end: CGPoint) -> Renderable? {
        model.selectedShape = shape
        step { model.mouseDown(with: makeDMouseEvent(at: start)) }
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: end))
        model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: end))
        return model.drawings.value.last
    }

    private func colors(of handler: Handler<Int>) -> () -> [Int] {
        var received: [Int] = []
        handler.value(self) { received.append($0) }
        return { received }
    }

    // MARK: - Mouse without a view

    func test_mouseEvents_withoutView_doNothing() {
        model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 10, y: 10)))
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 20, y: 20)))
        model.mouseMoved(with: makeDMouseEvent(.mouseMoved, at: CGPoint(x: 30, y: 30)))

        assertEqual(model.currentMouseLocation, .zero)
        XCTAssertFalse(model.isTracking.value)
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    // MARK: - Creating drawings

    func test_mouseDown_arrow_createsArrowWithSelectedStyle() {
        attachView()
        model.selectedColor = .red
        model.brushWidth = 7
        model.selectedShape = .arrow

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 50, y: 60))) }

        let line = model.drawings.value.first as? RenderableLine
        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertEqual(line?.isArrow, true)
        XCTAssertEqual(line?.strokeColor, .red)
        XCTAssertEqual(line?.fillColor, .red)
        XCTAssertEqual(line?.lineWidth, 7)
        XCTAssertTrue(model.isTracking.value)
        assertEqual(model.currentMouseLocation, CGPoint(x: 50, y: 60))
        XCTAssertEqual(undo.undoActionName, Copy("drawing.undo.drawAction", Copy("renderable.type.arrow"), model.screenName))
    }

    func test_mouseDown_line_createsPlainLine() {
        attachView()
        model.selectedColor = .blue
        model.brushWidth = 4
        model.selectedShape = .line

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        let line = model.drawings.value.first as? RenderableLine
        XCTAssertEqual(line?.isArrow, false)
        XCTAssertEqual(line?.strokeColor, .blue)
        XCTAssertEqual(line?.fillColor, .blue)
        XCTAssertEqual(line?.lineWidth, 4)
    }

    func test_mouseDown_highlighter_createsWideTranslucentStroke() {
        attachView()
        model.selectedColor = .yellow
        model.brushWidth = 8
        model.selectedShape = .highlighter

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        let line = model.drawings.value.first as? RenderableLine
        XCTAssertEqual(line?.isHighlighter, true)
        XCTAssertEqual(line?.isArrow, false)
        XCTAssertNil(line?.fillColor)
        XCTAssertEqual(line?.strokeColor, NSColor.yellow.withAlphaComponent(RenderableLine.Metrics.highlighterAlpha))
        XCTAssertEqual(line?.lineWidth, 24)
    }

    func test_mouseDown_autoNumberOff_attachesNoBadge() {
        attachView()
        Persistence.autoNumberSteps.value = false
        model.selectedShape = .arrow

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        XCTAssertNil(model.drawings.value.first?.stepBadge)
    }

    func test_mouseDown_autoNumberOn_attachesCountingBadgeAtStartInDrawingColor() {
        attachView()
        Persistence.autoNumberSteps.value = true
        model.selectedColor = .red
        model.selectedShape = .arrow

        for index in 1...3 {
            let start = CGPoint(x: 10 * CGFloat(index), y: 5)
            step { model.mouseDown(with: makeDMouseEvent(at: start)) }
            step { model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: start.x + 40, y: 60))) }
            step { model.mouseUp(with: makeDMouseEvent(at: CGPoint(x: start.x + 40, y: 60))) }
        }

        XCTAssertEqual(model.drawings.value.compactMap { $0.stepBadge?.number }, [1, 2, 3])
        XCTAssertEqual(model.drawings.value.first?.stepBadge?.center, CGPoint(x: 10, y: 5))
        XCTAssertEqual(model.drawings.value.first?.stepBadge?.fillColor, .red)

        step { model.clearDrawings() }
        XCTAssertEqual(model.nextStepNumber, 1)
    }

    func test_mouseDown_autoNumberOn_penAndHighlighterGetNoBadge_rectAndCircleDo() {
        attachView()
        Persistence.autoNumberSteps.value = true

        for shape in [DrawingViewModel.Shape.line, .highlighter] {
            model.selectedShape = shape
            step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }
            XCTAssertNil(model.drawings.value.last?.stepBadge, "\(shape)")
            model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 5, y: 5)))
        }

        for shape in [DrawingViewModel.Shape.rect, .circle] {
            model.selectedShape = shape
            step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }
            XCTAssertNotNil(model.drawings.value.last?.stepBadge, "\(shape)")
            model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 5, y: 5)))
        }
    }

    func test_mouseDown_autoNumberOn_textGetsNoBadge() {
        attachView()
        Persistence.autoNumberSteps.value = true
        model.selectedShape = .text

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        XCTAssertTrue(model.drawings.value.allSatisfy { $0.stepBadge == nil })
    }

    func test_mouseDown_blur_createsBlurRectWithoutBadge() {
        attachView()
        Persistence.autoNumberSteps.value = true
        model.selectedShape = .blur

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        let blur = model.drawings.value.first as? RenderableBlur
        XCTAssertNotNil(blur)
        XCTAssertNil(blur?.stepBadge)
    }

    func test_mouseUp_blur_withoutScreen_coversAreaWithFlatColour() {
        attachView()   // not in a window, so no screen to capture
        let blur = draw(.blur, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 90, y: 60)) as? RenderableBlur

        XCTAssertEqual(blur?.isUnavailable, true)
        XCTAssertNil(blur?.snapshot)
        XCTAssertTrue(backdropRequests.isEmpty)
    }

    func test_mouseUp_blur_capturesAreaBelowAndPixelatesIt() throws {
        let screen = try attachViewOnScreen()
        backdropImage = makeBackdropImage(width: 160, height: 100)

        let blur = draw(.blur, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 90, y: 60)) as? RenderableBlur

        let request = try XCTUnwrap(backdropRequests.first)
        XCTAssertEqual(backdropRequests.count, 1)
        let id = try XCTUnwrap(screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber)
        XCTAssertEqual(request.display, CGDirectDisplayID(id.int32Value))
        let area = try XCTUnwrap(request.rect)
        XCTAssertEqual(area.size.width, 80, accuracy: 0.5)
        XCTAssertEqual(area.size.height, 50, accuracy: 0.5)
        // Display coordinates run down from the top-left corner
        let window = try XCTUnwrap(canvas.window)
        let expected = window.convertToScreen(canvas.convert(CGRect(x: 10, y: 10, width: 80, height: 50), to: nil))
        XCTAssertEqual(area.minX, expected.minX - screen.frame.minX, accuracy: 0.5)
        XCTAssertEqual(area.minY, screen.frame.maxY - expected.maxY, accuracy: 0.5)

        XCTAssertNotNil(blur?.snapshot)
        XCTAssertEqual(blur?.isUnavailable, false)
    }

    func test_mouseUp_blur_captureFails_coversAreaWithFlatColour() throws {
        _ = try attachViewOnScreen()
        backdropImage = nil

        let blur = draw(.blur, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 90, y: 60)) as? RenderableBlur

        XCTAssertEqual(backdropRequests.count, 1)
        XCTAssertNil(blur?.snapshot)
        XCTAssertEqual(blur?.isUnavailable, true)
    }

    func test_mouseUp_otherShapes_doNotCaptureTheScreen() throws {
        _ = try attachViewOnScreen()
        draw(.rect, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 90, y: 60))
        XCTAssertTrue(backdropRequests.isEmpty)
    }

    private func makeBackdropImage(width: Int, height: Int) -> CGImage {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    // MARK: - Fade-out ink

    func test_fadeOut_off_schedulesNothing() {
        attachView()
        Persistence.fadeOutInk.value = false
        draw(.line, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 80, y: 10))
        XCTAssertTrue(scheduled.isEmpty)
    }

    func test_fadeOut_on_waitsChosenSecondsThenFadesAndRemovesTheDrawing() {
        attachView()
        Persistence.fadeOutInk.value = true
        Persistence.fadeOutSeconds.value = 10
        let line = draw(.line, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 80, y: 10))

        XCTAssertEqual(scheduled.count, 1)
        XCTAssertEqual(scheduled.first?.delay, 10)
        XCTAssertEqual(line?.opacity, 1)

        runScheduled()   // the wait is over: first fade step
        XCTAssertEqual(try XCTUnwrap(line?.opacity), 0.9, accuracy: 0.001)
        XCTAssertEqual(model.drawings.value.count, 1)

        var lastOpacity = line?.opacity ?? 1
        while !scheduled.isEmpty && model.drawings.value.count == 1 {
            runScheduled()
            if model.drawings.value.count == 1 {
                XCTAssertLessThan(line?.opacity ?? 1, lastOpacity)
                lastOpacity = line?.opacity ?? 1
            }
        }

        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertEqual(lastOpacity, 0, accuracy: 0.001)
        XCTAssertTrue(scheduled.isEmpty)
    }

    func test_fadeOut_drawingClearedMeanwhile_stopsQuietly() {
        attachView()
        Persistence.fadeOutInk.value = true
        draw(.line, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 80, y: 10))
        step { model.clearDrawings() }

        runScheduled()

        XCTAssertTrue(scheduled.isEmpty, "nothing left to fade, so no further steps are scheduled")
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_fadeOut_expiry_isNotAnUndoStep() {
        attachView()
        Persistence.fadeOutInk.value = true
        draw(.line, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 80, y: 10))
        let undoCountBefore = undo.canUndo

        while !scheduled.isEmpty { runScheduled() }

        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertEqual(undo.canUndo, undoCountBefore)
        XCTAssertEqual(undo.undoActionName, Copy("drawing.undo.drawAction", Copy("renderable.type.line"), model.screenName))
    }

    func test_fadeOut_textAndBlur_neverFade() throws {
        _ = try attachViewOnScreen()
        Persistence.fadeOutInk.value = true
        draw(.blur, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 90, y: 60))
        XCTAssertTrue(scheduled.isEmpty)

        model.selectedShape = .text
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 50, y: 50)))
        model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 50, y: 50)))
        XCTAssertTrue(scheduled.isEmpty)
    }

    func test_fadeOut_tinyClickUndone_schedulesNothing() {
        attachView()
        Persistence.fadeOutInk.value = true
        model.selectedShape = .line
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 10, y: 10))) }
        model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 10, y: 10)))
        XCTAssertTrue(scheduled.isEmpty)
    }

    func test_mouseDown_rect_createsTranslucentRect() {
        attachView()
        model.selectedColor = .green
        model.brushWidth = 9
        model.selectedShape = .rect

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        let rect = model.drawings.value.first as? RenderableRect
        XCTAssertNotNil(rect)
        XCTAssertEqual(rect?.strokeColor, .green)
        XCTAssertEqual(rect?.fillColor, NSColor.green.withAlphaComponent(0.2))
        XCTAssertEqual(rect?.lineWidth, 1)
    }

    func test_mouseDown_circle_createsUnfilledCircle() {
        attachView()
        model.selectedColor = .yellow
        model.selectedShape = .circle

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        let circle = model.drawings.value.first as? RenderableCircle
        XCTAssertNotNil(circle)
        XCTAssertEqual(circle?.strokeColor, .yellow)
        XCTAssertNil(circle?.fillColor)
        XCTAssertEqual(circle?.lineWidth, 1)
    }

    func test_mouseDown_text_notEditing_createsText() {
        attachView()
        canvas.isEditingText = false
        model.selectedColor = .orange
        model.selectedShape = .text

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        let text = model.drawings.value.first as? RenderableText
        XCTAssertNotNil(text)
        XCTAssertEqual(text?.strokeColor, .orange)
    }

    func test_mouseDown_text_whileEditingText_createsNothing() {
        attachView()
        canvas.isEditingText = true
        model.selectedShape = .text

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 5, y: 5))) }

        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertTrue(model.isTracking.value)
    }

    // MARK: - Dragging

    func test_mouseDragged_newDrawing_extendsItAndAppliesModification() {
        attachView()
        model.enableModification.value = false
        var updates = 0
        model.drawings.value(self) { _ in updates += 1 }
        model.selectedShape = .rect
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 100, y: 100))) }
        updates = 0

        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 200, y: 160)))

        let rect = model.drawings.value.first
        assertEqual(rect?.path.bounds ?? .null, CGRect(x: 100, y: 100, width: 100, height: 60))
        XCTAssertEqual(rect?.isModified, false)
        XCTAssertEqual(updates, 1)
        assertEqual(model.currentMouseLocation, CGPoint(x: 200, y: 160))

        model.enableModification.value = true
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 210, y: 170)))
        XCTAssertEqual(rect?.isModified, true)
    }

    func test_mouseDragged_notTracking_onlyUpdatesLocation() {
        attachView()
        let rect = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        let bounds = rect?.path.bounds ?? .null

        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 400, y: 400)))

        XCTAssertFalse(model.isTracking.value)
        assertEqual(model.currentMouseLocation, CGPoint(x: 400, y: 400))
        assertEqual(rect?.path.bounds ?? .null, bounds)
        XCTAssertEqual(model.drawings.value.count, 1)
    }

    func test_spaceHeld_mouseDownOnDrawing_dragInside_translatesIt() {
        attachView()
        let rect = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        model.enableTranslation = true   // Space held

        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 150, y: 150))) }
        XCTAssertTrue(model.drawingTranslating.value === rect)
        XCTAssertEqual(model.drawings.value.count, 1)

        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 160, y: 170)))
        assertEqual(rect?.path.bounds ?? .null, CGRect(x: 110, y: 120, width: 100, height: 100))
    }

    func test_spaceHeld_mouseDownOnDrawing_fastDragPastItsEdge_stillTranslates() {
        attachView()
        let rect = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        model.enableTranslation = true   // Space held
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 150, y: 150))) }

        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 400, y: 450)))

        assertEqual(rect?.path.bounds ?? .null, CGRect(x: 350, y: 400, width: 100, height: 100))
    }

    func test_spaceHeld_mouseDownOnLine_dragOffTheStroke_keepsFollowingTheMouse() {
        attachView()
        let line = draw(.line, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 300, y: 100)) as? RenderableLine
        model.enableTranslation = true   // Space held
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 200, y: 105))) }
        XCTAssertTrue(model.drawingTranslating.value === line)

        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 200, y: 145)))
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 260, y: 185)))

        XCTAssertEqual(line?.interpolationPoints.first?.x ?? 0, 160, accuracy: 0.001)
        XCTAssertEqual(line?.interpolationPoints.first?.y ?? 0, 180, accuracy: 0.001)
    }

    func test_mouseDownOnDrawing_withoutSpace_drawsOverIt() {
        attachView()
        let rect = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        let bounds = rect?.path.bounds ?? .null

        let line = draw(.line, from: CGPoint(x: 150, y: 150), to: CGPoint(x: 190, y: 160))

        XCTAssertNil(model.drawingTranslating.value)
        XCTAssertTrue(line is RenderableLine)
        XCTAssertEqual(model.drawings.value.count, 2)
        assertEqual(rect?.path.bounds ?? .null, bounds)   // the drawing underneath stays put
    }

    func test_spacePressedWhileDrawing_movesTheDrawingBeingMade() throws {
        attachView()
        model.selectedShape = .rect
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 100, y: 100))) }
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 200, y: 200)))
        let rect = try XCTUnwrap(model.drawings.value.last)
        let bounds = rect.path.bounds

        model.spacePressed(isPressed: true)
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 230, y: 210)))
        assertEqual(rect.path.bounds, bounds.offsetBy(dx: 30, dy: 10))   // moved, not resized

        model.spacePressed(isPressed: false)
        model.mouseDragged(with: makeDMouseEvent(.leftMouseDragged, at: CGPoint(x: 260, y: 240)))
        XCTAssertEqual(rect.path.bounds.width, bounds.width + 30, accuracy: 0.001, "drawing again once Space is released")
    }

    // MARK: - Mouse up / moved

    func test_mouseUp_tinyDrawing_isUndone() {
        attachView()
        model.selectedShape = .line
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 10, y: 10))) }
        XCTAssertEqual(model.drawings.value.count, 1)

        model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 10, y: 10)))

        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertFalse(model.isTracking.value)
    }

    func test_mouseUp_drawnLine_isKept() {
        attachView()
        let line = draw(.line, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 80, y: 10))

        XCTAssertNotNil(line)
        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertFalse(model.isTracking.value)
    }

    func test_mouseUp_withoutDrawingInProgress_keepsDrawings() {
        attachView()
        draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        model.enableTranslation = true   // Space held
        step { model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 150, y: 150))) } // translation, no new drawing

        model.mouseUp(with: makeDMouseEvent(.leftMouseUp, at: CGPoint(x: 150, y: 150)))

        XCTAssertEqual(model.drawings.value.count, 1)
    }

    func test_mouseMoved_updatesLocation() {
        attachView()
        model.mouseMoved(with: makeDMouseEvent(.mouseMoved, at: CGPoint(x: 33, y: 44)))
        assertEqual(model.currentMouseLocation, CGPoint(x: 33, y: 44))
    }

    // MARK: - Double click / resizing

    func test_doubleClick_onRect_startsResizing() {
        attachView()
        let rect = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))

        model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 150, y: 150), clicks: 2))

        XCTAssertTrue(model.drawingResizing.value === rect)
        XCTAssertEqual(rect?.resizeView.isHidden, false)
        XCTAssertEqual(model.drawings.value.count, 1)
    }

    func test_doubleClick_onCircle_startsResizing() {
        attachView()
        let circle = draw(.circle, from: CGPoint(x: 150, y: 150), to: CGPoint(x: 200, y: 150))

        model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 150, y: 150), clicks: 2))

        XCTAssertTrue(model.drawingResizing.value === circle)
    }

    func test_doubleClick_onLine_doesNotResize() {
        attachView()
        draw(.line, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 300, y: 100))

        model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 200, y: 100), clicks: 2))

        XCTAssertNil(model.drawingResizing.value)
    }

    func test_mouseDown_whileResizing_endsResizingWithoutDrawing() {
        attachView()
        let rect = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 150, y: 150), clicks: 2))

        model.mouseDown(with: makeDMouseEvent(at: CGPoint(x: 500, y: 500)))

        XCTAssertNil(model.drawingResizing.value)
        XCTAssertEqual(rect?.resizeView.isHidden, true)
        XCTAssertEqual(model.drawings.value.count, 1)
    }

    // MARK: - Keyboard

    func test_keyDown_colorKeys_sendIndexAndPersistIt() {
        let received = colors(of: model.colorKeyboardKeyHandler)
        let keys = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5]

        for (index, key) in keys.enumerated() {
            model.keyDown(with: makeDKeyEvent(key))
            XCTAssertEqual(Persistence.lastSelectedColorIndex.value, index)
        }

        XCTAssertEqual(received(), [0, 1, 2, 3, 4])
    }

    func test_keyDown_shapeKeys_sendShapeIndex() {
        let received = colors(of: model.shapeKeyboardKeyHandler)

        [kVK_ANSI_A, kVK_ANSI_L, kVK_ANSI_R, kVK_ANSI_C, kVK_ANSI_T].forEach {
            model.keyDown(with: makeDKeyEvent($0))
        }

        XCTAssertEqual(received(), [0, 1, 2, 3, 4])
    }

    func test_keyDown_repeat_isIgnored() {
        let received = colors(of: model.colorKeyboardKeyHandler)
        model.keyDown(with: makeDKeyEvent(kVK_ANSI_1, isRepeat: true))
        XCTAssertEqual(received(), [])
        XCTAssertNil(Persistence.lastSelectedColorIndex.value)
    }

    func test_keyDown_unhandledKey_sendsNothing() {
        let colorsReceived = colors(of: model.colorKeyboardKeyHandler)
        let shapesReceived = colors(of: model.shapeKeyboardKeyHandler)
        model.keyDown(with: makeDKeyEvent(kVK_ANSI_Z))
        XCTAssertEqual(colorsReceived(), [])
        XCTAssertEqual(shapesReceived(), [])
        XCTAssertFalse(model.enableTranslation)
    }

    func test_keyDown_slash_withAndWithoutOption_sendsMatchingHandler() {
        var slash = 0
        var optionSlash = 0
        model.slashKeyboardKeyHandler.value(self) { slash += 1 }
        model.optionSlashKeyboardKeyHandler.value(self) { optionSlash += 1 }

        model.keyDown(with: makeDKeyEvent(kVK_ANSI_Slash))
        XCTAssertEqual([slash, optionSlash], [1, 0])

        model.keyDown(with: makeDKeyEvent(kVK_ANSI_Slash, .option))
        XCTAssertEqual([slash, optionSlash], [1, 1])
    }

    func test_space_downAndUp_togglesTranslation() {
        model.keyDown(with: makeDKeyEvent(kVK_Space))
        XCTAssertTrue(model.enableTranslation)

        model.keyUp(with: makeDKeyEvent(kVK_ANSI_A, type: .keyUp))
        XCTAssertTrue(model.enableTranslation, "only Space ends translation")

        model.keyUp(with: makeDKeyEvent(kVK_Space, type: .keyUp))
        XCTAssertFalse(model.enableTranslation)
    }

    func test_escape_withDrawings_clearsThemUndoably() {
        attachView()
        canvas.drawingDetectView.isHidden = false
        canvas.drawingDetectView.areaFrame = CGRect(x: 1, y: 2, width: 3, height: 4)
        let line = draw(.line, from: CGPoint(x: 10, y: 10), to: CGPoint(x: 80, y: 10))

        step { model.keyDown(with: makeDKeyEvent(kVK_Escape)) }

        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertTrue(canvas.drawingDetectView.isHidden)
        assertEqual(canvas.drawingDetectView.areaFrame, .zero)
        XCTAssertEqual(undo.undoActionName, Copy("drawing.undo.clearAction", model.screenName))

        undo.undo()
        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertTrue(model.drawings.value.first === line)

        undo.redo()
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_escape_withoutDrawings_clearsUndoHistory() {
        let line = RenderableLine(origin: .zero, isArrow: false)
        step { model.append(drawing: line) }
        step { model.remove(drawing: line) }
        XCTAssertTrue(undo.canUndo)

        model.keyDown(with: makeDKeyEvent(kVK_Escape))

        XCTAssertFalse(undo.canUndo)
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_backspace_removesLastDrawing() {
        let first = RenderableLine(origin: .zero, isArrow: false)
        let second = RenderableRect(origin: .zero)
        step {
            model.append(drawing: first)
            model.append(drawing: second)
        }

        step { model.keyDown(with: makeDKeyEvent(kVK_Delete)) }

        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertTrue(model.drawings.value.first === first)
    }

    func test_backspace_withoutDrawings_doesNothing() {
        model.keyDown(with: makeDKeyEvent(kVK_Delete))
        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertFalse(undo.canUndo)
    }

    func test_flagsChanged_changesNothing() {
        model.flagsChanged(with: makeDKeyEvent(kVK_Shift, .shift, type: .flagsChanged))
        XCTAssertFalse(model.enableTranslation)
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_canHandle_knownAndUnknownKeys() {
        KeyCodes.allCases.forEach { XCTAssertTrue(model.canHandle(key: UInt16($0)), "key \($0)") }
        XCTAssertFalse(model.canHandle(key: UInt16(kVK_Tab)))
        XCTAssertFalse(model.canHandle(key: UInt16(kVK_ANSI_Z)))
    }

    // MARK: - prepare

    func test_prepare_defaultColor_winsOverLastSelected() {
        Persistence.defaultColorIndex.value = 2
        Persistence.lastSelectedColorIndex.value = 4
        let colorsReceived = colors(of: model.colorKeyboardKeyHandler)
        let shapes = colors(of: model.shapeKeyboardKeyHandler)

        model.prepare()

        XCTAssertEqual(colorsReceived(), [2])
        XCTAssertEqual(shapes(), [0])
        XCTAssertEqual(Persistence.lastSelectedColorIndex.value, 2)
    }

    func test_prepare_noDefault_usesLastSelected() {
        Persistence.lastSelectedColorIndex.value = 3
        let colorsReceived = colors(of: model.colorKeyboardKeyHandler)

        model.prepare()

        XCTAssertEqual(colorsReceived(), [3])
    }

    func test_prepare_noSavedColor_onlySelectsArrow() {
        let colorsReceived = colors(of: model.colorKeyboardKeyHandler)
        let shapes = colors(of: model.shapeKeyboardKeyHandler)

        model.prepare()

        XCTAssertEqual(colorsReceived(), [])
        XCTAssertEqual(shapes(), [0])
    }

    func test_prepare_outOfRangeColor_isIgnored() {
        Persistence.defaultColorIndex.value = Constants.colors.count
        let colorsReceived = colors(of: model.colorKeyboardKeyHandler)

        model.prepare()

        XCTAssertEqual(colorsReceived(), [])
    }

    // MARK: - removeWhenClickOut

    func test_removeWhenClickOut_removesOnlyDrawingsUnderTheMouse() {
        attachView()
        let hit = draw(.rect, from: CGPoint(x: 100, y: 100), to: CGPoint(x: 200, y: 200))
        let missed = draw(.rect, from: CGPoint(x: 400, y: 400), to: CGPoint(x: 500, y: 500))
        model.currentMouseLocation = CGPoint(x: 150, y: 150)

        step { model.removeWhenClickOut() }

        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertTrue(model.drawings.value.first === missed)
        XCTAssertFalse(model.drawings.value.contains { $0 === hit })
    }

    // MARK: - Recording

    func test_recordingState_updatesRecordButton() {
        attachView()
        recorder.isRecording.value = true
        XCTAssertTrue(canvas.recordButton.isRecording)
        recorder.isRecording.value = false
        XCTAssertFalse(canvas.recordButton.isRecording)
    }

    func test_recordScreenRequested_withoutWindow_doesNothing() {
        attachView()
        model.recordScreenRequested()
        XCTAssertTrue(recorder.recordCalls.isEmpty)
        XCTAssertEqual(recorder.stopCalls, 0)
    }

    func test_recordScreenRequested_notRecording_startsRecordingSelectedArea() throws {
        let screen = try attachViewOnScreen()
        let area = CGRect(x: 40, y: 50, width: 300, height: 200)
        canvas.drawingDetectView.isHidden = true
        canvas.drawingDetectView.areaFrame = area
        canvas.drawingDetectView.restore(selectionFrame: area.insetBy(dx: -canvas.drawingDetectView.borderWidth / 2,
                                                                      dy: -canvas.drawingDetectView.borderWidth / 2))
        let recorded = expectation(description: "record called")
        recorder.onRecord = { recorded.fulfill() }

        model.recordScreenRequested()
        wait(for: [recorded], timeout: 2)

        let expectedArea = model.getAreaRectScreenShot(screen)
        let number = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber
        XCTAssertEqual(recorder.recordCalls.count, 1)
        XCTAssertEqual(recorder.recordCalls.first?.displayId, number.map { CGDirectDisplayID($0.int32Value) })
        assertEqual(recorder.recordCalls.first?.rect ?? .null, expectedArea ?? .zero)
        XCTAssertEqual(recorder.stopCalls, 0)
    }

    func test_recordScreenRequested_noArea_recordsFullScreen() throws {
        _ = try attachViewOnScreen()
        canvas.drawingDetectView.areaFrame = .zero
        let recorded = expectation(description: "record called")
        recorder.onRecord = { recorded.fulfill() }

        model.recordScreenRequested()
        wait(for: [recorded], timeout: 2)

        XCTAssertEqual(recorder.recordCalls.count, 1)
        XCTAssertNil(recorder.recordCalls.first?.rect ?? nil)
    }

    func test_recordScreenRequested_whileRecording_stopsAndClears() throws {
        _ = try attachViewOnScreen()
        recorder.isRecording.value = true
        canvas.drawingDetectView.isHidden = false
        canvas.drawingDetectView.areaFrame = CGRect(x: 1, y: 1, width: 10, height: 10)
        step { model.append(drawing: RenderableRect(origin: .zero)) }

        step { model.recordScreenRequested() }

        XCTAssertEqual(recorder.stopCalls, 1)
        XCTAssertTrue(recorder.recordCalls.isEmpty)
        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertTrue(canvas.drawingDetectView.isHidden)
        assertEqual(canvas.drawingDetectView.areaFrame, .zero)
        XCTAssertFalse(canvas.recordButton.isRecording)
    }

    func test_getAreaRectScreenShot_flipsSelectedAreaIntoScreenCoordinates() throws {
        let screen = try attachViewOnScreen()
        let area = CGRect(x: 40, y: 50, width: 300, height: 200)
        canvas.drawingDetectView.areaFrame = area
        canvas.drawingDetectView.restore(selectionFrame: area.insetBy(dx: -canvas.drawingDetectView.borderWidth / 2,
                                                                      dy: -canvas.drawingDetectView.borderWidth / 2))

        let rect = model.getAreaRectScreenShot(screen)

        let menuBar = NSApplication.shared.mainMenu?.menuBarHeight ?? 0
        assertEqual(rect ?? .null, CGRect(x: 40, y: screen.frame.height - 50 - 200 + menuBar, width: 300, height: 200))
    }

    func test_getAreaRectScreenShot_withoutArea_isNil() throws {
        let screen = try requireDScreen()
        XCTAssertNil(model.getAreaRectScreenShot(screen), "no view")

        attachView()
        canvas.drawingDetectView.areaFrame = .zero
        XCTAssertNil(model.getAreaRectScreenShot(screen), "empty area")
    }

    // MARK: - Screenshots

    func test_screenshotRequested_withoutWindow_doesNothing() {
        attachView()
        model.screenshotRequested()
        model.copyScreenshotRequested()
        XCTAssertTrue(shooter.captureCalls.isEmpty)
        XCTAssertTrue(shooter.clipboardCalls.isEmpty)
    }

    func test_screenshotRequested_capturesThenClearsOnCompletion() throws {
        let screen = try attachViewOnScreen()
        let area = CGRect(x: 10, y: 20, width: 100, height: 80)
        canvas.drawingDetectView.isHidden = false
        canvas.drawingDetectView.areaFrame = area
        canvas.drawingDetectView.restore(selectionFrame: area.insetBy(dx: -canvas.drawingDetectView.borderWidth / 2,
                                                                      dy: -canvas.drawingDetectView.borderWidth / 2))
        step { model.append(drawing: RenderableRect(origin: .zero)) }
        let shapes = colors(of: model.shapeKeyboardKeyHandler)

        model.screenshotRequested()

        XCTAssertEqual(shooter.captureCalls.count, 1)
        XCTAssertTrue(shooter.captureCalls.first?.screen === screen)
        assertEqual(shooter.captureCalls.first?.rect ?? .null, model.getAreaRectScreenShot(screen) ?? .zero)
        XCTAssertTrue(canvas.drawingDetectView.isHidden)
        XCTAssertNotNil(Persistence.lastSelectedArea.value, "selected area remembered")
        XCTAssertEqual(model.drawings.value.count, 1, "cleared only after capture")

        step { shooter.captureCalls.first?.completion() }

        XCTAssertTrue(model.drawings.value.isEmpty)
        assertEqual(canvas.drawingDetectView.areaFrame, .zero)
        XCTAssertEqual(shapes(), [0])
    }

    func test_copyScreenshotRequested_withoutArea_copiesWholeScreen() throws {
        let screen = try attachViewOnScreen()
        canvas.drawingDetectView.areaFrame = .zero
        model.copyScreenshotRequested()
        XCTAssertEqual(shooter.clipboardCalls.count, 1)
        XCTAssertTrue(shooter.clipboardCalls.first?.screen === screen)
        XCTAssertNil(shooter.clipboardCalls.first?.rect)
    }

    func test_copyScreenshotRequested_withArea_copiesThatArea_andKeepsDrawingsAndSelection() throws {
        let screen = try attachViewOnScreen()
        let area = CGRect(x: 10, y: 20, width: 100, height: 80)
        canvas.drawingDetectView.isHidden = false
        canvas.drawingDetectView.areaFrame = area
        canvas.drawingDetectView.restore(selectionFrame: area.insetBy(dx: -canvas.drawingDetectView.borderWidth / 2,
                                                                      dy: -canvas.drawingDetectView.borderWidth / 2))
        step { model.append(drawing: RenderableRect(origin: .zero)) }

        model.copyScreenshotRequested()

        XCTAssertEqual(shooter.clipboardCalls.count, 1)
        assertEqual(shooter.clipboardCalls.first?.rect ?? .null, model.getAreaRectScreenShot(screen) ?? .zero)
        XCTAssertTrue(canvas.drawingDetectView.isHidden, "selection overlay hidden while capturing")
        XCTAssertNotNil(Persistence.lastSelectedArea.value, "selected area remembered")

        step { shooter.clipboardCalls.first?.completion() }

        XCTAssertFalse(canvas.drawingDetectView.isHidden, "selection overlay back after capture")
        assertEqual(canvas.drawingDetectView.areaFrame, area)
        XCTAssertEqual(model.drawings.value.count, 1)
    }

    // MARK: - App-wide event bindings

    func test_saveEvent_takesScreenshot() throws {
        let screen = try attachViewOnScreen()
        events.saveRequested.send()
        XCTAssertEqual(shooter.captureCalls.count, 1)
        XCTAssertTrue(shooter.captureCalls.first?.screen === screen)
    }

    func test_copyEvent_copiesScreenshot() throws {
        _ = try attachViewOnScreen()
        events.copyRequested.send()
        XCTAssertEqual(shooter.clipboardCalls.count, 1)
    }

    func test_recordEvent_startsRecording() throws {
        _ = try attachViewOnScreen()
        let recorded = expectation(description: "record called")
        recorder.onRecord = { recorded.fulfill() }

        events.recordRequested.send()

        wait(for: [recorded], timeout: 2)
        XCTAssertEqual(recorder.recordCalls.count, 1)
    }

    func test_defaultColorEvent_selectsAndPersistsColor() {
        let received = colors(of: model.colorKeyboardKeyHandler)
        events.defaultColorChanged.send(3)
        XCTAssertEqual(received(), [3])
        XCTAssertEqual(Persistence.lastSelectedColorIndex.value, 3)
    }

    func test_screenChangedEvent_swapsDrawings() {
        step { model.append(drawing: RenderableRect(origin: .zero)) }
        events.screenChanged.send((old: nil, new: NSScreen()))
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_getAreaRectScreenShot_withoutMainMenu_ignoresMenuBar() throws {
        let screen = try attachViewOnScreen()
        let area = CGRect(x: 40, y: 50, width: 300, height: 200)
        canvas.drawingDetectView.areaFrame = area
        canvas.drawingDetectView.restore(selectionFrame: area.insetBy(dx: -canvas.drawingDetectView.borderWidth / 2,
                                                                      dy: -canvas.drawingDetectView.borderWidth / 2))
        let mainMenu = NSApplication.shared.mainMenu
        NSApplication.shared.mainMenu = nil
        defer { NSApplication.shared.mainMenu = mainMenu }

        let rect = model.getAreaRectScreenShot(screen)

        assertEqual(rect ?? .null, CGRect(x: 40, y: screen.frame.height - 50 - 200, width: 300, height: 200))
    }

    // MARK: - Screen changes

    func test_screenChanged_cachesOldScreenAndRestoresIt() {
        let screen = NSScreen()
        let drawing = RenderableRect(origin: .zero)
        step { model.append(drawing: drawing) }

        model.screenChanged(screens: (old: screen, new: nil))
        XCTAssertEqual(model.drawings.value.count, 1, "leaving a screen keeps the current drawings")
        XCTAssertTrue(undo.canUndo)
        step { model.clearDrawings() }

        model.screenChanged(screens: (old: nil, new: screen))
        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertTrue(model.drawings.value.first === drawing)
        XCTAssertFalse(undo.canUndo, "undo history cleared")
    }

    func test_screenChanged_newScreenWithoutCache_startsEmpty() {
        step { model.append(drawing: RenderableRect(origin: .zero)) }

        model.screenChanged(screens: (old: nil, new: NSScreen()))

        XCTAssertTrue(model.drawings.value.isEmpty)
        XCTAssertFalse(undo.canUndo)
    }

    func test_screenChanged_noScreens_keepsDrawingsAndHistory() {
        step { model.append(drawing: RenderableRect(origin: .zero)) }

        model.screenChanged(screens: (old: nil, new: nil))

        XCTAssertEqual(model.drawings.value.count, 1)
        XCTAssertTrue(undo.canUndo)
    }

    // MARK: - Undo / redo

    func test_append_undoRemoves_redoAppends() {
        let drawing = RenderableRect(origin: .zero)
        step { model.append(drawing: drawing) }
        XCTAssertEqual(undo.undoActionName, Copy("drawing.undo.drawAction", Copy("renderable.type.rectangle"), model.screenName))

        undo.undo()
        XCTAssertTrue(model.drawings.value.isEmpty)

        undo.redo()
        XCTAssertTrue(model.drawings.value.first === drawing)
    }

    func test_remove_text_removesItFromSuperview() {
        let text = RenderableText(origin: .zero)
        canvas.addSubview(text)
        step { model.append(drawing: text) }

        step { model.remove(drawing: text) }

        XCTAssertNil(text.superview)
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_remove_resizingDrawing_endsResizing() {
        let rect = RenderableRect(origin: .zero)
        canvas.addSubview(rect)
        step { model.append(drawing: rect) }
        model.drawingResizing.value = rect

        step { model.remove(drawing: rect) }

        XCTAssertNil(model.drawingResizing.value)
        XCTAssertNil(rect.superview)
    }

    func test_remove_otherDrawing_keepsResizing() {
        let rect = RenderableRect(origin: .zero)
        let line = RenderableLine(origin: .zero, isArrow: true)
        step {
            model.append(drawing: rect)
            model.append(drawing: line)
        }
        model.drawingResizing.value = rect

        step { model.remove(drawing: line) }

        XCTAssertTrue(model.drawingResizing.value === rect)
        XCTAssertTrue(model.drawings.value.first === rect)
    }

    func test_clearDrawings_removesTextViewsAndUndoRestores() {
        let text = RenderableText(origin: .zero)
        let rect = RenderableRect(origin: .zero)
        canvas.addSubview(text)
        step {
            model.append(drawing: text)
            model.append(drawing: rect)
        }

        step { model.clearDrawings() }
        XCTAssertNil(text.superview)
        XCTAssertTrue(model.drawings.value.isEmpty)

        undo.undo()
        XCTAssertEqual(model.drawings.value.count, 2)
        XCTAssertEqual(undo.redoActionName, Copy("drawing.undo.clearAction", model.screenName))

        undo.redo()
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_restore_setsDrawingsAndUndoClears() {
        let rect = RenderableRect(origin: .zero)
        step { model.restore(drawings: [rect]) }
        XCTAssertTrue(model.drawings.value.first === rect)

        undo.undo()
        XCTAssertTrue(model.drawings.value.isEmpty)
    }

    func test_clearDrawingResizing_withoutResizing_isSafe() {
        model.clearDrawingResizing()
        XCTAssertNil(model.drawingResizing.value)
    }

    // MARK: - screenName

    func test_screenName_withoutWindow_isUnknown() {
        XCTAssertEqual(model.screenName, Copy("error.unknownScreenName"))
        attachView()
        XCTAssertEqual(model.screenName, Copy("error.unknownScreenName"))
    }

    func test_screenName_onScreen_isDisplayName() throws {
        let screen = try attachViewOnScreen()
        XCTAssertEqual(model.screenName, screen.displayName ?? Copy("error.unknownScreenName"))
    }
}
