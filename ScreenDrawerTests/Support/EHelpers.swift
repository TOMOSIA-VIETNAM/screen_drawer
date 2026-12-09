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

/// Builds a `DrawingView` through its only initializer, `init(coder:)`, without loading the storyboard.
func eMakeDrawingView(frame: NSRect = NSRect(x: 0, y: 0, width: 800, height: 600)) -> DrawingView {
    let data = try! NSKeyedArchiver.archivedData(withRootObject: NSView(frame: frame), requiringSecureCoding: false)
    let coder = try! NSKeyedUnarchiver(forReadingFrom: data)
    coder.requiresSecureCoding = false
    let view = DrawingView(coder: coder)!
    coder.finishDecoding()
    view.frame = frame
    return view
}

/// An off-screen window (never ordered front) to give views a window without showing anything.
func eMakeWindow(size: NSSize = NSSize(width: 800, height: 600)) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless,
                          backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    return window
}

func eMouseEvent(_ type: NSEvent.EventType, at point: CGPoint) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0, windowNumber: 0,
                       context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
}

func eMouseExitedEvent(at point: CGPoint) -> NSEvent {
    NSEvent.enterExitEvent(with: .mouseExited, location: point, modifierFlags: [], timestamp: 0, windowNumber: 0,
                           context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)!
}

/// Runs `body` with a bitmap graphics context as the current one, so `draw(_:)` has somewhere to draw.
func eWithGraphicsContext(_ body: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 10, pixelsHigh: 10, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    body()
    NSGraphicsContext.restoreGraphicsState()
}

/// Lets queued main-queue blocks (e.g. `DispatchQueue.main.async`) run before continuing.
func eDrainMainQueue(_ testCase: XCTestCase) {
    let drained = testCase.expectation(description: "main queue drained")
    DispatchQueue.main.async { drained.fulfill() }
    testCase.wait(for: [drained], timeout: 1)
}

/// Access to the private subviews of `DrawingView`, found by type.
extension DrawingView {
    var eMenuView: MenuView { subviews.compactMap { $0 as? MenuView }.first! }
    var eColorView: ColorView { subviews.compactMap { $0 as? ColorView }.first! }
    var eShortcutView: InfoView { subviews.compactMap { $0 as? InfoView }.first! }
    var eCloseButton: NSButton {
        subviews.compactMap { $0 as? NSButton }.first { $0.toolTip == Copy("statusMenu.hide") }!
    }
    /// The halo is added before the brush.
    var eCursorHalo: InteractionDisabledView { subviews.compactMap { $0 as? InteractionDisabledView }.first! }
    var eBrush: InteractionDisabledView { subviews.compactMap { $0 as? InteractionDisabledView }.last! }
    var eHaloRing: CALayer { eCursorHalo.layer!.sublayers!.first! }
}

func eCenter(of view: NSView) -> CGPoint {
    CGPoint(x: view.frame.midX, y: view.frame.midY)
}

/// Depth-first search for the first descendant of the given type.
func eFirstSubview<T: NSView>(of type: T.Type, in view: NSView) -> T? {
    for subview in view.subviews {
        if let match = subview as? T ?? eFirstSubview(of: type, in: subview) { return match }
    }
    return nil
}
