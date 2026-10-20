//
//  HandlerTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class HandlerTests: XCTestCase {

    func test_send_deliversToEveryWatcherInOrder() {
        let handler = Handler<Int>()
        let owner = NSObject()
        var received: [String] = []
        handler.value(owner) { received.append("a\($0)") }
        handler.value(owner) { received.append("b\($0)") }
        handler.send(1)
        handler.send(2)
        XCTAssertEqual(received, ["a1", "b1", "a2", "b2"])
    }

    func test_value_doesNotDeliverOnSubscribe() {
        let handler = Handler<Int>()
        let owner = NSObject()
        var received: [Int] = []
        handler.value(owner) { received.append($0) }
        XCTAssertEqual(received, [])
    }

    func test_value_nilDeallocator_isIgnored() {
        let handler = Handler<Int>()
        var count = 0
        handler.value(nil) { _ in count += 1 }
        handler.send(1)
        XCTAssertEqual(count, 0)
    }

    func test_send_deallocatedOwner_stopsReceiving_othersStillDo() {
        let handler = Handler<Int>()
        var gone: NSObject? = NSObject()
        let kept = NSObject()
        var goneCount = 0
        var keptCount = 0
        handler.value(gone) { _ in goneCount += 1 }
        handler.value(kept) { _ in keptCount += 1 }
        gone = nil
        handler.send(1)
        XCTAssertEqual(goneCount, 0)
        XCTAssertEqual(keptCount, 1)
    }

    func test_sendVoid_notifiesWatchers() {
        let handler = Handler<Void>()
        let owner = NSObject()
        var count = 0
        handler.value(owner) { count += 1 }
        handler.send()
        XCTAssertEqual(count, 1)
    }
}
