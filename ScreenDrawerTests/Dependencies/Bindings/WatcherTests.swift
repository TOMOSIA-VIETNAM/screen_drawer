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

private final class WatcherProbe: Watcher {
    var values: [Int] = []
    var onMainThread: [Bool] = []
    var voidCalls = 0
    func receive(value: Int) {
        values.append(value)
        onMainThread.append(Thread.isMainThread)
    }
    func ping() { voidCalls += 1 }
    func double(value: Int) -> Int { value * 2 }
}

private struct ValueWatcher: Watcher {
    var deallocator: AnyObject? { nil }
}

final class WatcherTests: XCTestCase {

    func test_deallocator_isSelf() {
        let probe = WatcherProbe()
        XCTAssertTrue(probe.deallocator === probe)
        XCTAssertNil(ValueWatcher().deallocator)
    }

    func test_weakValue_callsMethod_whileAlive() {
        let probe = WatcherProbe()
        let binding = probe.weak(WatcherProbe.receive(value:))
        XCTAssertTrue(binding.0 === probe)
        binding.1(4)
        XCTAssertEqual(probe.values, [4])
    }

    func test_weakValue_afterDeallocation_doesNothing() {
        var probe: WatcherProbe? = WatcherProbe()
        // Keep only the closure: the tuple's first element is the (strong) deallocator itself
        let call = probe!.weak(WatcherProbe.receive(value:)).1
        weak var weakProbe = probe
        probe = nil
        XCTAssertNil(weakProbe, "the closure must not retain the watcher")
        call(4)   // must not crash
    }

    func test_weakVoid_callsMethod_whileAlive_andNothingAfterDeallocation() {
        var probe: WatcherProbe? = WatcherProbe()
        let call = probe!.weak(WatcherProbe.ping).1
        call()
        XCTAssertEqual(probe?.voidCalls, 1)
        weak var weakProbe = probe
        probe = nil
        XCTAssertNil(weakProbe, "the closure must not retain the watcher")
        call()   // must not crash
    }

    func test_weakReturning_returnsValue_whileAlive() throws {
        let probe = WatcherProbe()
        let function = probe.weak(WatcherProbe.double(value:))
        XCTAssertEqual(try function(3), 6)
    }

    func test_weakReturning_afterDeallocation_throwsNilSelf() {
        var probe: WatcherProbe? = WatcherProbe()
        let function = probe!.weak(WatcherProbe.double(value:))
        probe = nil
        XCTAssertThrowsError(try function(3)) { error in
            XCTAssertEqual(error as? WatcherError, .nilSelf)
        }
    }

    func test_weakReturning_inDelegate_fallsBackToDefaultAfterDeallocation() {
        let delegate = Delegate<Int, Int>(-1)
        var probe: WatcherProbe? = WatcherProbe()
        delegate.action = probe!.weak(WatcherProbe.double(value:))
        XCTAssertEqual(delegate.execute(5), 10)
        probe = nil
        XCTAssertEqual(delegate.execute(5), -1)
    }

    func test_plusEquals_sameQueue_deliversSynchronously() {
        let handler = Handler<Int>()
        let probe = WatcherProbe()
        handler += probe.weak(WatcherProbe.receive(value:))
        handler.send(1)
        XCTAssertEqual(probe.values, [1])
    }

    func test_plusEquals_sendFromOtherQueue_deliversOnSubscribingQueue() {
        let handler = Handler<Int>()
        let probe = WatcherProbe()
        handler += probe.weak(WatcherProbe.receive(value:))   // subscribed on main
        let sent = expectation(description: "sent")
        DispatchQueue.global().async {
            handler.send(7)
            sent.fulfill()
        }
        wait(for: [sent], timeout: 1)
        let delivered = expectation(description: "delivered")
        DispatchQueue.main.async { delivered.fulfill() }
        wait(for: [delivered], timeout: 1)
        XCTAssertEqual(probe.values, [7])
        XCTAssertEqual(probe.onMainThread, [true])
    }

    func test_plusEquals_watchable_deliversCurrentValueOnSubscribe() {
        let watchable = Watchable(3)
        let probe = WatcherProbe()
        watchable += probe.weak(WatcherProbe.receive(value:))
        watchable.value = 4
        XCTAssertEqual(probe.values, [3, 4])
    }

    func test_plusEquals_void_callsMethodOnSend() {
        let handler = Handler<Void>()
        let probe = WatcherProbe()
        handler += probe.weak(WatcherProbe.ping)
        handler.send()
        handler.send()
        XCTAssertEqual(probe.voidCalls, 2)
    }

    func test_plusEquals_doesNotRetainWatcher() {
        let handler = Handler<Int>()
        let voidHandler = Handler<Void>()
        var probe: WatcherProbe? = WatcherProbe()
        weak var weakProbe = probe
        handler += probe!.weak(WatcherProbe.receive(value:))
        voidHandler += probe!.weak(WatcherProbe.ping)
        probe = nil
        XCTAssertNil(weakProbe, "subscribing must not keep the watcher alive")
    }
}
