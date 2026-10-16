//
//  CHelpers.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import Cocoa

/// A pan gesture whose state, location and translation are set by the test, so the gesture's
/// action method can be driven without a real mouse.
final class CFakePanGesture: NSPanGestureRecognizer {
    var fakeState: NSGestureRecognizer.State = .possible
    var fakeLocation: CGPoint = .zero
    var fakeTranslation: CGPoint = .zero

    override var state: NSGestureRecognizer.State {
        get { fakeState }
        set { fakeState = newValue }
    }

    override func location(in view: NSView?) -> NSPoint { fakeLocation }
    override func translation(in view: NSView?) -> NSPoint { fakeTranslation }

    /// Sends this gesture to `target`'s `action` in the given state.
    func cSend(_ state: NSGestureRecognizer.State, to target: NSObject, action: Selector,
               location: CGPoint? = nil, translation: CGPoint? = nil) {
        fakeState = state
        if let location = location { fakeLocation = location }
        if let translation = translation { fakeTranslation = translation }
        _ = target.perform(action, with: self)
    }
}

/// Runs `draw` inside a fresh bitmap graphics context of the given size and returns the bitmap.
func cRenderBitmap(width: Int = 200, height: Int = 200, _ draw: () -> Void) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.current?.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

/// Alpha of the pixel at `point` given in drawing coordinates (origin bottom-left).
func cAlpha(_ rep: NSBitmapImageRep, at point: CGPoint) -> CGFloat {
    rep.colorAt(x: Int(point.x), y: rep.pixelsHigh - 1 - Int(point.y))?.alphaComponent ?? 0
}

/// The points of every element of `path`, in order (first associated point of each element,
/// or the end point for curves).
func cElementPoints(_ path: NSBezierPath) -> [(NSBezierPath.ElementType, CGPoint)] {
    (0 ..< path.elementCount).map { index in
        var points = [CGPoint](repeating: .zero, count: 3)
        let type = path.element(at: index, associatedPoints: &points)
        return (type, type == .curveTo ? points[2] : points[0])
    }
}
