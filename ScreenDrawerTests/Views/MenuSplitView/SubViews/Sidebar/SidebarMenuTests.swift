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

final class SidebarMenuTests: XCTestCase {

    func test_allCases_areSettingsPagesThenAboutCloseInOrder() {
        XCTAssertEqual(SidebarMenu.allCases, [.general, .drawing, .effects, .shortcuts, .about, .close])
    }

    func test_settingPage_mapsEachSettingsItemToItsPage() {
        XCTAssertEqual(SidebarMenu.allCases.map { $0.settingPage },
                       [.general, .drawing, .effects, .shortcuts, nil, nil])
        // Every page is reachable from the sidebar
        XCTAssertEqual(Set(SidebarMenu.allCases.compactMap { $0.settingPage }), Set(SettingViewController.Page.allCases))
    }

    func test_title_isLocalisedPerItem() {
        XCTAssertEqual(SidebarMenu.general.title, Copy("sidebar.general"))
        XCTAssertEqual(SidebarMenu.drawing.title, Copy("sidebar.drawing"))
        XCTAssertEqual(SidebarMenu.effects.title, Copy("sidebar.effects"))
        XCTAssertEqual(SidebarMenu.shortcuts.title, Copy("sidebar.shortcuts"))
        XCTAssertEqual(SidebarMenu.about.title, Copy("sidebar.about"))
        XCTAssertEqual(SidebarMenu.close.title, Copy("sidebar.close"))
    }

    func test_icon_isAssetPerItem() {
        XCTAssertEqual(SidebarMenu.general.icon.name(), "iconSettings")
        XCTAssertEqual(SidebarMenu.drawing.icon.name(), "iconDrawing")
        XCTAssertEqual(SidebarMenu.effects.icon.name(), "iconEffects")
        XCTAssertEqual(SidebarMenu.shortcuts.icon.name(), "iconShortcuts")
        XCTAssertEqual(SidebarMenu.about.icon.name(), "iconAbout")
        XCTAssertEqual(SidebarMenu.close.icon.name(), "iconCloseSetting")
    }
}
