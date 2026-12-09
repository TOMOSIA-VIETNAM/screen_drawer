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
