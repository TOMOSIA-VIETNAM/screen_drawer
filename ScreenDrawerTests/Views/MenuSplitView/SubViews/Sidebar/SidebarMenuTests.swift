//
//  SidebarMenuTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class SidebarMenuTests: XCTestCase {

    func test_allCases_areSettingsAboutCloseInOrder() {
        XCTAssertEqual(SidebarMenu.allCases, [.settings, .about, .close])
    }

    func test_title_isLocalisedPerItem() {
        XCTAssertEqual(SidebarMenu.settings.title, Copy("sidebar.settings"))
        XCTAssertEqual(SidebarMenu.about.title, Copy("sidebar.about"))
        XCTAssertEqual(SidebarMenu.close.title, Copy("sidebar.close"))
    }

    func test_icon_isAssetPerItem() {
        XCTAssertEqual(SidebarMenu.settings.icon.name(), "iconSettings")
        XCTAssertEqual(SidebarMenu.about.icon.name(), "iconAbout")
        XCTAssertEqual(SidebarMenu.close.icon.name(), "iconCloseSetting")
    }
}
