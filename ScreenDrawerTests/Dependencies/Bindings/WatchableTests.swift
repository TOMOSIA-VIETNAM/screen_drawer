//
//  WatchableTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class WatchableTests: XCTestCase {

    func test_subscribe_deliversCurrentValueImmediately_thenChanges() {
        let watchable = Watchable(1)
        let owner = NSObject()
        var received: [Int] = []
        watchable.value(owner) { received.append($0) }
        watchable.value = 2
        XCTAssertEqual(received, [1, 2])
    }

    func test_setSameValue_stillNotifies() {
        let watchable = Watchable(1)
        let owner = NSObject()
        var received: [Int] = []
        watchable.value(owner) { received.append($0) }
        watchable.value = 1
        XCTAssertEqual(received, [1, 1])
    }

    func test_subscribe_nilDeallocator_neitherStoresNorDelivers() {
        let watchable = Watchable(1)
        var received: [Int] = []
        watchable.value(nil) { received.append($0) }
        watchable.value = 2
        XCTAssertEqual(received, [1], "the current value is still handed to the caller once")
    }

    func test_send_setsValue_andNotifiesOnce() {
        let watchable = Watchable("a")
        let owner = NSObject()
        var received: [String] = []
        watchable.value(owner) { received.append($0) }
        watchable.send("b")
        XCTAssertEqual(watchable.value, "b")
        XCTAssertEqual(received, ["a", "b"])
    }

    func test_update_resendsCurrentValue() {
        let array = NSMutableArray(array: [1])
        let watchable = Watchable(array)
        let owner = NSObject()
        var counts: [Int] = []
        watchable.value(owner) { counts.append($0.count) }
        array.add(2)
        watchable.update()
        XCTAssertEqual(counts, [1, 2])
    }
}
