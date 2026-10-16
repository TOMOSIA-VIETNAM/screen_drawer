//
//  FHelpers.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

/// Stands in for `Screenshotter.shared`: a chosen (or no) save folder, and a picker that only counts calls.
final class FFakeSaveFolder: SaveFolderProviding {
    var screenshotDirectory: URL?
    let screenshotLocationChangedHandler: Handler<Void> = .init()
    private(set) var pickerCalls = 0

    init(directory: URL? = nil) {
        screenshotDirectory = directory
    }

    func showLocationPicker() -> URL? {
        pickerCalls += 1
        return nil
    }
}

/// A pan gesture whose state, location and translation are set by the test instead of by real touches.
final class FFakePanGesture: NSPanGestureRecognizer {
    var fakeState: NSGestureRecognizer.State = .possible
    var fakeLocation: NSPoint = .zero
    var fakeTranslation: NSPoint = .zero

    override var state: NSGestureRecognizer.State {
        get { fakeState }
        set { fakeState = newValue }
    }

    override func location(in view: NSView?) -> NSPoint { fakeLocation }

    override func translation(in view: NSView?) -> NSPoint { fakeTranslation }
}

/// Decodes an archive of `root` as an instance of `type`, which runs `type`'s `init?(coder:)`.
func fDecode<T: NSObject>(_ type: T.Type, archiving root: NSObject) throws -> T? {
    let data = try NSKeyedArchiver.archivedData(withRootObject: root, requiringSecureCoding: false)
    let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
    unarchiver.requiresSecureCoding = false
    unarchiver.setClass(type, forClassName: NSStringFromClass(Swift.type(of: root)))
    defer { unarchiver.finishDecoding() }
    return unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? T
}

func fMouseEvent(_ type: NSEvent.EventType, at point: NSPoint, window: NSWindow? = nil) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                       windowNumber: window?.windowNumber ?? 0, context: nil, eventNumber: 0,
                       clickCount: 1, pressure: 1)!
}

/// Every view of the given type below `view` (depth first), not including `view` itself.
func fDescendants<T: NSView>(of view: NSView, _ type: T.Type) -> [T] {
    view.subviews.flatMap { ([$0 as? T].compactMap { $0 }) + fDescendants(of: $0, type) }
}

/// An off-screen window to host views under test; never ordered front.
func fHostWindow(size: NSSize = NSSize(width: 800, height: 600)) -> NSWindow {
    let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                          backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    return window
}
