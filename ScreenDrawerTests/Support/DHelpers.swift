//
//  DHelpers.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

/// Every `qd.*` key the drawing view model / controller tests can write, directly or through the canvas.
let dDrawingPersistenceKeys = [
    "qd.lastSelectedColorIndex",
    "qd.defaultColorIndex",
    "qd.lastSelectedShapeIndex",
    "qd.infoMessageHidden",
    "qd.lowerToolbarHidden",
    "qd.lastSelectedArea",
]

func makeDKeyEvent(_ code: Int, _ flags: NSEvent.ModifierFlags = [], type: NSEvent.EventType = .keyDown, isRepeat: Bool = false) -> NSEvent {
    NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: 0,
                     windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "",
                     isARepeat: isRepeat, keyCode: UInt16(code))!
}

func makeDMouseEvent(_ type: NSEvent.EventType = .leftMouseDown, at point: CGPoint, clicks: Int = 1) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                       windowNumber: 0, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1)!
}

/// A `DrawingViewController` from Main.storyboard with its view loaded (viewDidLoad and bindings ran).
/// `beforeLoad` runs between instantiation and `viewDidLoad`, to replace injectable properties.
func makeDDrawingController(beforeLoad: (DrawingViewController) -> Void = { _ in }) -> DrawingViewController {
    let storyboard = NSStoryboard(name: "Main", bundle: Bundle(for: DrawingViewModel.self))
    let controller = storyboard.instantiateController(withIdentifier: "DrawingViewController") as! DrawingViewController
    beforeLoad(controller)
    _ = controller.view
    return controller
}

/// A borderless, never ordered-front window hosting `controller`, laid out over `frame`.
func makeDWindow(for controller: NSViewController, frame: CGRect) -> NSWindow {
    let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    window.contentViewController = controller
    window.setFrame(frame, display: false)
    window.contentView?.layoutSubtreeIfNeeded()
    return window
}

/// The first attached screen, or skips the test (the screen-dependent paths need a real `NSScreen`).
func requireDScreen() throws -> NSScreen {
    guard let screen = NSScreen.screens.first else { throw XCTSkip("No screen attached") }
    return screen
}

final class DFakeScreenRecorder: ScreenRecording {
    let isRecording: Watchable<Bool> = .init(false)
    var recordCalls: [(rect: CGRect?, displayId: CGDirectDisplayID)] = []
    var stopCalls = 0
    var onRecord: (() -> Void)?

    func record(rect: CGRect?, displayId: CGDirectDisplayID) {
        recordCalls.append((rect, displayId))
        onRecord?()
    }

    func stop() {
        stopCalls += 1
        isRecording.send(false)
    }
}

final class DFakeScreenshotter: ScreenCapturing {
    var captureCalls: [(screen: NSScreen, rect: CGRect?, completion: () -> Void)] = []
    var clipboardCalls: [(screen: NSScreen, rect: CGRect?, completion: () -> Void)] = []

    func capture(screen: NSScreen, rect: CGRect?, completion: @escaping () -> Void) {
        captureCalls.append((screen, rect, completion))
    }

    func captureToClipboard(screen: NSScreen, rect: CGRect?, completion: @escaping () -> Void) {
        clipboardCalls.append((screen, rect, completion))
    }
}
