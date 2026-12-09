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

final class RenderableTextTests: XCTestCase {

    private var sandbox: PersistenceSandbox!

    override func setUp() {
        super.setUp()
        sandbox = PersistenceSandbox(keys: ["qd.defaultTextFont", "qd.defaultTextSize"])
    }

    override func tearDown() {
        sandbox.restore()
        super.tearDown()
    }

    // MARK: - Helpers

    /// Lets the main queue run the blocks already enqueued (the text's async frame updates).
    private func drainMainQueue() {
        let done = expectation(description: "main queue drained")
        DispatchQueue.main.async { done.fulfill() }
        wait(for: [done], timeout: 1)
    }

    private func gesture<T: NSGestureRecognizer>(_ type: T.Type, of text: RenderableText) -> T? {
        text.textView.gestureRecognizers.compactMap { $0 as? T }.first { Swift.type(of: $0) == type }
    }

    private func mouseEvent(_ type: NSEvent.EventType) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                           context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }

    // MARK: - init

    func test_init_usesFontAndSizeChosenInPreferences() {
        Persistence.defaultTextFont.value = FontFamily.lato.fontFamily
        Persistence.defaultTextSize.value = 30

        let text = RenderableText(origin: .zero)

        XCTAssertEqual(text.font, .lato)
        XCTAssertEqual(text.size, 30)
        XCTAssertEqual(text.textView.font, FontFamily.lato.font(size: 30))
    }

    func test_init_withoutPreferences_usesDefaultFontAndSize() {
        let text = RenderableText(origin: .zero)

        XCTAssertEqual(text.font, Constants.defaultFontFamily)
        XCTAssertEqual(text.size, Constants.defaultFontSize)
    }

    func test_init_setsUpReadOnlyPlaceholderTextView() {
        let text = RenderableText(origin: CGPoint(x: 7, y: 8))

        XCTAssertEqual(text.textView.string, Copy("renderable.text.default"))
        XCTAssertFalse(text.textView.isEditable)
        XCTAssertFalse(text.textView.isRichText)
        XCTAssertTrue(text.textView.delegate === text)
        XCTAssertTrue(text.textView.superview === text)
        assertEqual(text.textView.frame.origin, .zero)
        XCTAssertEqual(text.textView.textContainerInset, NSSize(width: 4, height: 4))
        XCTAssertEqual(text.lineWidth, 0.01, accuracy: 0.0001)
        assertEqual(text.path.bounds, CGRect(x: 7, y: 8, width: 50, height: 50))
        XCTAssertEqual(text.trackingAreas.count, 1)
        XCTAssertFalse(text.isEditing)
        XCTAssertFalse(text.isPlaced)
        XCTAssertEqual(text.actionName, Copy("renderable.type.text"))
    }

    func test_init_addsDragAndDoubleClickGestures() {
        let text = RenderableText(origin: .zero)

        XCTAssertNotNil(gesture(NSPanGestureRecognizer.self, of: text))
        XCTAssertEqual(gesture(NSClickGestureRecognizer.self, of: text)?.numberOfClicksRequired, 2)
    }

    func test_init_frameFollowsTextViewSize() {
        let text = RenderableText(origin: .zero)

        drainMainQueue()

        XCTAssertEqual(text.frame.size, text.textView.frame.size)
        XCTAssertGreaterThan(text.frame.width, 0)
    }

    // MARK: - font / size / color

    func test_settingFontAndSize_updatesTextViewFont() {
        let text = RenderableText(origin: .zero)

        text.font = .lato
        text.size = 44

        XCTAssertEqual(text.textView.font, FontFamily.lato.font(size: 44))
    }

    func test_strokeColor_colorsTextAndBorder_nilKeepsPreviousColor() {
        let text = RenderableText(origin: .zero)

        text.strokeColor = .red
        XCTAssertEqual(text.textView.textColor, .red)
        XCTAssertEqual(text.textView.layer?.borderColor, NSColor.red.cgColor)

        text.strokeColor = nil
        XCTAssertEqual(text.textView.textColor, .red)
        XCTAssertEqual(text.textView.layer?.borderColor, NSColor.red.cgColor)
    }

    // MARK: - moving

    func test_mouseMovedTo_doesNotChangeFrame() {
        let text = RenderableText(origin: .zero)
        text.frame = CGRect(x: 1, y: 2, width: 30, height: 40)

        text.mouseMoved(to: CGPoint(x: 500, y: 500))

        XCTAssertEqual(text.frame, CGRect(x: 1, y: 2, width: 30, height: 40))
    }

    func test_translate_movesFrameAndPath() {
        let text = RenderableText(origin: .zero)
        text.frame = CGRect(x: 10, y: 20, width: 30, height: 40)

        text.translate(by: CGPoint(x: 5, y: -5))

        assertEqual(text.frame, CGRect(x: 15, y: 15, width: 30, height: 40))
        assertEqual(text.path.bounds, CGRect(x: 15, y: 15, width: 30, height: 40))
    }

    func test_dragGesture_movesTextByPointerDelta() {
        let text = RenderableText(origin: .zero)
        text.frame = CGRect(x: 10, y: 20, width: 30, height: 40)
        let pan = gesture(NSPanGestureRecognizer.self, of: text)!
        let fake = CFakePanGesture()

        fake.cSend(.began, to: text, action: pan.action!, location: CGPoint(x: 100, y: 100))
        XCTAssertEqual(text.currentPoint, CGPoint(x: 100, y: 100))
        fake.cSend(.changed, to: text, action: pan.action!, location: CGPoint(x: 115, y: 95))
        fake.cSend(.changed, to: text, action: pan.action!, location: CGPoint(x: 120, y: 95))

        assertEqual(text.frame, CGRect(x: 30, y: 15, width: 30, height: 40))
        assertEqual(text.path.bounds, text.frame)
        XCTAssertEqual(text.currentPoint, CGPoint(x: 120, y: 95))

        fake.cSend(.ended, to: text, action: pan.action!, location: CGPoint(x: 300, y: 300))
        assertEqual(text.frame, CGRect(x: 30, y: 15, width: 30, height: 40))
        XCTAssertEqual(text.currentPoint, CGPoint(x: 120, y: 95))
    }

    // MARK: - editing

    func test_doubleClick_startsEditingAndFocusesTextView() {
        let text = RenderableText(origin: .zero)
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 200, height: 200),
                              styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(text)
        var began = 0
        text.didBeginEditing = { began += 1 }

        text.handleDoubleTapGesture(gesture: nil)

        XCTAssertTrue(text.isEditing)
        XCTAssertTrue(text.textView.isEditable)
        XCTAssertTrue(text.textView.isSelectable)
        XCTAssertEqual(text.textView.layer?.borderWidth, 2)
        XCTAssertTrue(window.firstResponder === text.textView)
        XCTAssertEqual(began, 1)
        text.removeFromSuperview()
    }

    func test_doubleClick_outsideWindow_stillEntersEditing() {
        let text = RenderableText(origin: .zero)

        text.handleDoubleTapGesture(gesture: nil)

        XCTAssertTrue(text.isEditing)
    }

    func test_textDidEndEditing_leavesEditingThenNotifiesAfterDelay() {
        let text = RenderableText(origin: .zero)
        text.handleDoubleTapGesture(gesture: nil)
        let ended = expectation(description: "didEndEditing")
        var fired = false
        text.didEndEditing = { fired = true; ended.fulfill() }

        text.textDidEndEditing(Notification(name: NSText.didEndEditingNotification))

        XCTAssertFalse(text.isEditing)
        XCTAssertFalse(text.textView.isEditable)
        XCTAssertFalse(text.textView.isSelectable)
        XCTAssertEqual(text.textView.layer?.borderWidth, 0)
        XCTAssertFalse(fired, "didEndEditing is deferred")
        wait(for: [ended], timeout: 1)
        XCTAssertTrue(fired)
    }

    func test_textViewDidChangeSelection_notifiesBeginEditing() {
        let text = RenderableText(origin: .zero)
        var began = 0
        text.didBeginEditing = { began += 1 }

        text.textViewDidChangeSelection(Notification(name: NSTextView.didChangeSelectionNotification))

        XCTAssertEqual(began, 1)
    }

    func test_textDidChange_resizesToTextView() {
        let text = RenderableText(origin: .zero)
        drainMainQueue()
        text.textView.frame = CGRect(x: 5, y: 5, width: 300, height: 40) // as if the typed text grew it

        text.textDidChange(Notification(name: NSText.didChangeNotification, object: text.textView))
        drainMainQueue()

        assertEqual(text.textView.frame.origin, .zero)
        XCTAssertEqual(text.frame.size, NSSize(width: 300, height: 40))
    }

    func test_textDidChange_fromOtherObject_isIgnored() {
        let text = RenderableText(origin: .zero)
        drainMainQueue()
        text.textView.setFrameOrigin(CGPoint(x: 5, y: 5))

        text.textDidChange(Notification(name: NSText.didChangeNotification, object: nil))

        assertEqual(text.textView.frame.origin, CGPoint(x: 5, y: 5))
    }

    // MARK: - mouse tracking

    func test_mouseMovedWithEvent_notEditing_showsOpenHand() {
        let text = RenderableText(origin: .zero)
        NSCursor.arrow.set()

        text.mouseMoved(with: mouseEvent(.mouseMoved))

        XCTAssertEqual(NSCursor.current, NSCursor.openHand)
        NSCursor.pop()
    }

    func test_mouseMovedWithEvent_editing_keepsCursor() {
        let text = RenderableText(origin: .zero)
        text.isEditing = true
        NSCursor.arrow.set()

        text.mouseMoved(with: mouseEvent(.mouseMoved))

        XCTAssertEqual(NSCursor.current, NSCursor.arrow)
    }

    func test_mouseEntered_closesColorPanel() {
        let text = RenderableText(origin: .zero)
        NSColorPanel.shared.orderFront(nil)

        text.mouseEntered(with: NSEvent.enterExitEvent(with: .mouseEntered, location: .zero, modifierFlags: [],
                                                       timestamp: 0, windowNumber: 0, context: nil, eventNumber: 0,
                                                       trackingNumber: 0, userData: nil)!)

        XCTAssertFalse(NSColorPanel.shared.isVisible)
    }
}
