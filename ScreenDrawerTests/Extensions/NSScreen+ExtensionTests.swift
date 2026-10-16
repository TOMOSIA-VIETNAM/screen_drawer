//
//  NSScreen+ExtensionTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NSScreenExtensionTests: XCTestCase {

    private func info(vendor: UInt32, model: UInt32, serial: UInt32?, names: [String: String]?) -> [String: AnyObject] {
        var info: [String: AnyObject] = [
            kDisplayVendorID: NSNumber(value: vendor),
            kDisplayProductID: NSNumber(value: model),
        ]
        if let serial = serial { info[kDisplaySerialNumber] = NSNumber(value: serial) }
        if let names = names { info["DisplayProductName"] = names as NSDictionary }
        return info
    }

    func test_displayID_readsScreenNumber() {
        XCTAssertEqual(BFakeScreen(displayNumber: 77).displayID, 77)
    }

    func test_dockHeight_isGapBetweenFrameAndVisibleFrameBottom() {
        let screen = BFakeScreen(frame: NSRect(x: 0, y: 0, width: 800, height: 600),
                                 visibleFrame: NSRect(x: 0, y: 70, width: 800, height: 505))
        XCTAssertEqual(screen.dockHeight, 70)
    }

    func test_dockHeight_noDock_isZero() {
        let screen = BFakeScreen(frame: NSRect(x: 100, y: -50, width: 800, height: 600))
        XCTAssertEqual(screen.dockHeight, 0)
    }

    func test_displayNameIn_matchingInfo_returnsProductName() {
        let infos = [
            info(vendor: 1, model: 2, serial: 3, names: ["en_US": "Other"]),
            info(vendor: 9, model: 8, serial: 7, names: ["en_US": "Studio Display"]),
        ]
        XCTAssertEqual(NSScreen.displayName(in: infos, vendor: 9, model: 8, serial: 7), "Studio Display")
    }

    func test_displayNameIn_missingSerial_matchesSerialZero() {
        let infos = [info(vendor: 9, model: 8, serial: nil, names: ["en_US": "Built-in"])]
        XCTAssertEqual(NSScreen.displayName(in: infos, vendor: 9, model: 8, serial: 0), "Built-in")
        XCTAssertNil(NSScreen.displayName(in: infos, vendor: 9, model: 8, serial: 5))
    }

    func test_displayNameIn_differentVendorModelOrSerial_isNil() {
        let infos = [info(vendor: 9, model: 8, serial: 7, names: ["en_US": "X"])]
        XCTAssertNil(NSScreen.displayName(in: infos, vendor: 1, model: 8, serial: 7))
        XCTAssertNil(NSScreen.displayName(in: infos, vendor: 9, model: 1, serial: 7))
        XCTAssertNil(NSScreen.displayName(in: infos, vendor: 9, model: 8, serial: 1))
    }

    func test_displayNameIn_matchWithoutProductName_keepsLooking() {
        let infos = [
            info(vendor: 9, model: 8, serial: 7, names: nil),
            info(vendor: 9, model: 8, serial: 7, names: [:]),
            info(vendor: 9, model: 8, serial: 7, names: ["ja_JP": "Second"]),
        ]
        XCTAssertEqual(NSScreen.displayName(in: infos, vendor: 9, model: 8, serial: 7), "Second")
    }

    func test_displayNameIn_noInfos_isNil() {
        XCTAssertNil(NSScreen.displayName(in: [], vendor: 0, model: 0, serial: 0))
    }

    func test_displayInfos_existingRegistryClass_returnsItsInfo() {
        // Every Mac has exactly one platform expert device
        let infos = NSScreen.displayInfos(matching: "IOPlatformExpertDevice")
        XCTAssertFalse(infos.isEmpty)
        XCTAssertNil(NSScreen.displayName(in: infos, vendor: 0x7FFF_FFF0, model: 0, serial: 0))
    }

    func test_displayInfos_unknownRegistryClass_isEmpty() {
        XCTAssertTrue(NSScreen.displayInfos(matching: "ScreenDrawerTestsNoSuchClass").isEmpty)
    }

    func test_displayName_unknownDisplay_isNil() {
        // A display number no real display has: IOKit is queried but nothing matches it
        XCTAssertNil(BFakeScreen(displayNumber: 0x7FFF_FFF0).displayName)
    }
}
