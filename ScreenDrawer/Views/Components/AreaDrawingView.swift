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

class AreaDrawingView: NSView, Watcher {
    private let borderWidth: CGFloat = 10
    private var startPoint: NSPoint?
    private var endPoint: NSPoint?
    var areaFrame: CGRect = .zero
    var rectangle: CGRect = .zero
    var isDrawingRect: Watchable<Bool> = .init(false)
    var firstDisplay: Bool = false
    var isDragging: Watchable<Bool> = .init(false)
    var backgroundView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var areaView: NSView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    /// Finds the on-screen window under a point and lists the on-screen windows; replaceable so tests don't depend on real windows
    var windowAtPoint: (NSPoint) -> Window? = { WindowList.window(at: $0) }
    var allWindows: () -> [Window] = { WindowList.all() }

    private(set) var highlightWindowController: HighlightWindowController?
    private var mouseLocation: NSPoint = NSEvent.mouseLocation {
        didSet {
            if isHidden { return }
            if let window = windowAtPoint(mouseLocation),
               superview != nil, !isDrawingRect.value, firstDisplay {
                // The pointer moves within the same window most of the time: keep its highlight instead of rebuilding it
                if window.windowNumber != highlightWindowController?.windownNumber {
                    highlight(window: window)
                }
            } else {
                removeHighlight()
            }
        }
    }

    private func removeHighlight() {
        highlightWindowController?.close()
        highlightWindowController = nil
    }

    private func highlight(window: Window) {
        removeHighlight()
        highlightWindowController = HighlightWindowController()
        highlightWindowController?.highlight(frame: window.frame, animate: false)
        highlightWindowController?.showWindow(nil)
        highlightWindowController?.window?.order(.above, relativeTo: window.windowNumber)
        highlightWindowController?.windownNumber = window.windowNumber
        backgroundView.addHoleView(frame: self.window?.convertFromScreen(window.frame) ?? .zero)
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if let startPoint = startPoint, let endPoint = endPoint {
            let rect = NSRect(x: min(startPoint.x, endPoint.x),
                              y: min(startPoint.y, endPoint.y),
                              width: abs(startPoint.x - endPoint.x),
                              height: abs(startPoint.y - endPoint.y))
            areaView.frame = rect
            areaFrame = rect
            backgroundView.addHoleView(frame: rect)
        }
    }

    /// Called by the mouse-moved monitors: follows the pointer to highlight the window under it, except while a rect is drawn
    func trackMouse(at location: NSPoint) {
        if isDrawingRect.value { return }
        mouseLocation = location
    }

    private func registerMouseEvents() {
        // One handler for both monitors: mouse moves over this app (local) and over other apps (global)
        let handler: (NSEvent) -> Void = { [weak self] _ in self?.trackMouse(at: NSEvent.mouseLocation) }
        NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { handler($0); return $0 }
        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved], handler: handler)
    }

    func reset() {
        areaFrame = .zero
        startPoint = nil
        endPoint = nil
        rectangle = .zero
        areaView.frame = .zero
        backgroundView.layer?.mask = nil
    }

    private func setup() {
        NSTrackingArea.setup(in: self)

        wantsLayer = true
        layer?.masksToBounds = true
        areaView.wantsLayer = true
        areaView.layer?.masksToBounds = true
        areaView.layer?.cornerRadius = 5
        areaView.frame = areaFrame

        backgroundView.wantsLayer = true
        backgroundView.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.5).cgColor
        addSubview(backgroundView)
        addSubview(areaView)

        NSLayoutConstraint.activate(
            backgroundView.constraintsFillingSuperview()
        )

        registerMouseEvents()
        isDragging += weak(Function.isDragging(_:))
    }

    func isDragging(_ isDragging: Bool) {
        highlightWindowController?.window?.setIsVisible(!isDragging)
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        let image = NSImage(named: "iconLocation")!
        image.size = .init(width: 25, height: 25)
        NSCursor(image: image, hotSpot: .init(x: image.size.width / 2, y: image.size.height / 2)).set()
    }

    override func layout() {
        super.layout()
        updateDashBorder()
    }

    override func viewDidHide() {
        super.viewDidHide()
        removeHighlight()
    }

    private func updateDashBorder() {
        areaView.layer?.sublayers?.forEach({ layer in
            if layer as? CAShapeLayer != nil {
                layer.removeFromSuperlayer()
            }
        })
        areaView.addDashedBorder(color: .gray,
                                 lineWidth: 1,
                                 offset: .init(x: borderWidth, y: borderWidth))
    }

    override func mouseDown(with event: NSEvent) {
        isDrawingRect.value = true
        startPoint = convert(event.locationInWindow, from: nil)
        endPoint = startPoint
        setNeedsDisplay(bounds)
    }

    override func mouseDragged(with event: NSEvent) {
        isDragging.value = true
        endPoint = convert(event.locationInWindow, from: nil)
        setNeedsDisplay(bounds)
    }

    override func mouseUp(with event: NSEvent) {
        if areaFrame.width < 20 || areaFrame.height < 20 {
            let rect = allWindows()
                .first { $0.windowNumber == (highlightWindowController?.windownNumber ?? -1) }?.frame
            guard let rect = rect, let convertRect = window?.convertFromScreen(rect) else {
                // Nothing to select: start over, so the pointer highlights windows again
                reset()
                isDragging.value = false
                isDrawingRect.value = false
                return
            }
            areaView.frame = convertRect
            areaFrame = convertRect
            backgroundView.addHoleView(frame: convertRect)
            isDragging.value = false
            isDrawingRect.value = false
            return
        }
        if let startPoint = startPoint, let endPoint = endPoint {
            let rect = NSRect(x: min(startPoint.x, endPoint.x),
                              y: min(startPoint.y, endPoint.y),
                              width: abs(startPoint.x - endPoint.x),
                              height: abs(startPoint.y - endPoint.y))
            rectangle = rect
            areaFrame = rect
        }
        // The area is final before watchers hear that drawing stopped
        isDragging.value = false
        isDrawingRect.value = false

        startPoint = nil
        endPoint = nil
        setNeedsDisplay(bounds)
    }
}
