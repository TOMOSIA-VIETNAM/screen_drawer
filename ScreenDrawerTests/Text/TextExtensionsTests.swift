//
//  TextExtensionsTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class TextExtensionsTests: XCTestCase {

    private let url = URL(string: "https://example.com/a")!

    func test_textField_labelInit_showsAttributedString_andIsNotEditable() {
        let label = Text("Hi").color(.red)
        let field = NSTextField(label: label)
        XCTAssertEqual(field.attributedStringValue.string, "Hi")
        XCTAssertEqual(field.attributedStringValue.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor, .red)
        XCTAssertFalse(field.isEditable)
    }

    func test_textView_labelInit_isReadOnlyClear_withUnderlinedLinkStyle() {
        let label = Text("Link").color(.blue).link(url)
        let view = NSTextView(label: label)
        XCTAssertEqual(view.string, "Link")
        XCTAssertFalse(view.isEditable)
        XCTAssertFalse(view.isSelectable)
        XCTAssertEqual(view.backgroundColor, .clear)
        XCTAssertEqual(view.linkTextAttributes?[.foregroundColor] as? NSColor, .blue)
        XCTAssertEqual(view.linkTextAttributes?[.underlineStyle] as? Int, 1)
    }

    // MARK: LinkyTextView

    private func makeLinky(_ string: NSAttributedString, width: CGFloat = 300) -> LinkyTextView {
        let view = LinkyTextView(frame: NSRect(x: 0, y: 0, width: width, height: 100))
        view.textStorage?.setAttributedString(string)
        return view
    }

    func test_mouseMoved_resetsCursorToArrow() {
        let view = makeLinky(NSAttributedString(string: "x"))
        NSCursor.iBeam.set()
        let event = NSEvent.mouseEvent(with: .mouseMoved, location: .zero, modifierFlags: [], timestamp: 0,
                                       windowNumber: 0, context: nil, eventNumber: 0, clickCount: 0, pressure: 0)!
        view.mouseMoved(with: event)
        let drained = expectation(description: "main queue drained")
        DispatchQueue.main.async { drained.fulfill() }
        wait(for: [drained], timeout: 1)
        XCTAssertEqual(NSCursor.current, NSCursor.arrow)
    }

    func test_intrinsicContentSize_isUsedTextSize() {
        let view = makeLinky(NSAttributedString(string: "Some text"))
        let intrinsic = view.intrinsicContentSize
        let used = view.layoutManager!.usedRect(for: view.textContainer!).size
        XCTAssertEqual(intrinsic, used)
        XCTAssertGreaterThan(used.height, 0)
    }

    func test_intrinsicContentSize_noTextContainer_isNoIntrinsicMetric() {
        let view = LinkyTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 100), textContainer: nil)
        XCTAssertNil(view.textContainer)
        XCTAssertEqual(view.intrinsicContentSize, NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric))
    }

    func test_setFrameSize_narrowerWidth_wrapsToTallerIntrinsicHeight() {
        let view = makeLinky(NSAttributedString(string: String(repeating: "word ", count: 40)), width: 1000)
        let wide = view.intrinsicContentSize.height
        view.setFrameSize(NSSize(width: 80, height: 100))
        XCTAssertEqual(view.frame.width, 80)
        XCTAssertGreaterThan(view.intrinsicContentSize.height, wide)
    }

    func test_setFrameSize_sameWidth_onlyChangesHeight() {
        let view = makeLinky(NSAttributedString(string: "short"), width: 200)
        let before = view.intrinsicContentSize
        view.setFrameSize(NSSize(width: 200, height: 500))
        XCTAssertEqual(view.frame.size, NSSize(width: 200, height: 500))
        XCTAssertEqual(view.intrinsicContentSize, before)
    }

    private func click(_ view: LinkyTextView, characterAt index: Int) -> NSEvent {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 100), styleMask: [], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = view
        let glyphRect = view.layoutManager!.boundingRect(forGlyphRange: NSRange(location: index, length: 1), in: view.textContainer!)
        let point = NSPoint(x: glyphRect.midX + view.textContainerOrigin.x, y: glyphRect.midY + view.textContainerOrigin.y)
        return NSEvent.mouseEvent(with: .leftMouseDown, location: view.convert(point, to: nil), modifierFlags: [],
                                  timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                                  clickCount: 1, pressure: 1)!
    }

    func test_mouseDown_onLink_sendsURL() {
        let string = NSMutableAttributedString(string: "ab cd")
        string.addAttribute(.link, value: url, range: NSRange(location: 0, length: 2))
        let view = makeLinky(string)
        var received: [URL] = []
        view.linkHandler.value(self) { received.append($0) }
        view.mouseDown(with: click(view, characterAt: 0))
        XCTAssertEqual(received, [url])
    }

    func test_mouseDown_outsideLink_sendsNothing() {
        let string = NSMutableAttributedString(string: "ab cd")
        string.addAttribute(.link, value: url, range: NSRange(location: 0, length: 2))
        let view = makeLinky(string)
        var received: [URL] = []
        view.linkHandler.value(self) { received.append($0) }
        view.mouseDown(with: click(view, characterAt: 4))
        XCTAssertEqual(received, [])
    }

    func test_mouseDown_noTextContainer_sendsNothing() {
        let view = LinkyTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 100), textContainer: nil)
        var received: [URL] = []
        view.linkHandler.value(self) { received.append($0) }
        let event = NSEvent.mouseEvent(with: .leftMouseDown, location: .zero, modifierFlags: [], timestamp: 0,
                                       windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        view.mouseDown(with: event)
        XCTAssertEqual(received, [])
    }
}
