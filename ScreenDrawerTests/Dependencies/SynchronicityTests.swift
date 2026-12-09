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

private final class AsyncProbe: AsyncFunctions { }

final class SynchronicityTests: XCTestCase {

    func test_isMain_onMainThread_isTrue() {
        XCTAssertTrue(DispatchQueue.isMain)
        XCTAssertFalse(DispatchQueue.isBackground)
    }

    func test_isBackground_onBackgroundQueue_isTrue() {
        let done = expectation(description: "checked")
        DispatchQueue.background.async {
            XCTAssertTrue(DispatchQueue.isBackground)
            XCTAssertFalse(DispatchQueue.isMain)
            done.fulfill()
        }
        wait(for: [done], timeout: 1)
    }

    func test_isBackground_onOtherQueue_isFalse() {
        let done = expectation(description: "checked")
        DispatchQueue(label: "test.other").async {
            XCTAssertFalse(DispatchQueue.isBackground)
            XCTAssertFalse(DispatchQueue.isMain)
            done.fulfill()
        }
        wait(for: [done], timeout: 1)
    }

    func test_async_fromMain_runsLaterOnBackground() {
        let probe = AsyncProbe()
        let done = expectation(description: "ran")
        var ranImmediately = true
        probe.async {
            XCTAssertTrue(DispatchQueue.isBackground)
            done.fulfill()
        }
        ranImmediately = false
        wait(for: [done], timeout: 1)
        XCTAssertFalse(ranImmediately)
    }

    func test_async_fromBackground_runsInline() {
        let probe = AsyncProbe()
        var order: [String] = []
        DispatchQueue.background.sync {
            probe.async { order.append("code") }
            order.append("after")
        }
        XCTAssertEqual(order, ["code", "after"])
    }

    func test_asyncWithSelf_fromMain_passesSelfOnBackground() {
        let probe = AsyncProbe()
        let done = expectation(description: "ran")
        probe.async { (received: AsyncProbe) in
            XCTAssertTrue(received === probe)
            XCTAssertTrue(DispatchQueue.isBackground)
            done.fulfill()
        }
        wait(for: [done], timeout: 1)
    }

    func test_asyncWithSelf_fromBackground_runsInline() {
        let probe = AsyncProbe()
        var order: [String] = []
        DispatchQueue.background.sync {
            probe.async { (received: AsyncProbe) in
                XCTAssertTrue(received === probe)
                order.append("code")
            }
            order.append("after")
        }
        XCTAssertEqual(order, ["code", "after"])
    }

    func test_asyncWithSelf_deallocatedBeforeRun_skipsCode() {
        var probe: AsyncProbe? = AsyncProbe()
        var ran = false
        let gate = DispatchSemaphore(value: 0)
        DispatchQueue.background.async { gate.wait() }  // hold the queue until the probe is gone
        probe?.async { (_: AsyncProbe) in ran = true }
        probe = nil
        gate.signal()
        DispatchQueue.background.sync { }               // drain the queue
        XCTAssertFalse(ran)
    }

    func test_main_fromMain_runsInline() {
        let probe = AsyncProbe()
        var order: [String] = []
        probe.main { order.append("code") }
        order.append("after")
        XCTAssertEqual(order, ["code", "after"])
    }

    func test_main_fromBackground_runsOnMain() {
        let probe = AsyncProbe()
        let done = expectation(description: "ran")
        DispatchQueue.background.async {
            probe.main {
                XCTAssertTrue(Thread.isMainThread)
                done.fulfill()
            }
        }
        wait(for: [done], timeout: 1)
    }

    func test_mainWithSelf_fromMain_runsInline() {
        let probe = AsyncProbe()
        var received: AsyncProbe?
        probe.main { (p: AsyncProbe) in received = p }
        XCTAssertTrue(received === probe)
    }

    func test_mainWithSelf_fromBackground_passesSelfOnMain() {
        let probe = AsyncProbe()
        let done = expectation(description: "ran")
        DispatchQueue.background.async {
            probe.main { (received: AsyncProbe) in
                XCTAssertTrue(received === probe)
                XCTAssertTrue(Thread.isMainThread)
                done.fulfill()
            }
        }
        wait(for: [done], timeout: 1)
    }

    func test_mainWithSelf_deallocatedBeforeRun_skipsCode() {
        var probe: AsyncProbe? = AsyncProbe()
        var ran = false
        let scheduled = DispatchSemaphore(value: 0)
        DispatchQueue.background.async {
            probe?.main { (_: AsyncProbe) in ran = true }
            scheduled.signal()
        }
        scheduled.wait()   // main is blocked here, so the block cannot have run yet
        probe = nil
        let drained = expectation(description: "main drained")
        DispatchQueue.main.async { drained.fulfill() }
        wait(for: [drained], timeout: 1)
        XCTAssertFalse(ran)
    }
}
