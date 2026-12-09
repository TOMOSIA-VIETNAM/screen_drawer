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

final class MenuSplitViewControllerTests: XCTestCase {
    private var sut: MenuSplitViewController!

    override func setUp() {
        super.setUp()
        let storyboard = NSStoryboard(name: "Main", bundle: Bundle(for: MenuSplitViewController.self))
        sut = storyboard.instantiateController(withIdentifier: "menuSplitVC") as? MenuSplitViewController
        _ = sut.view
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    private var sidebar: SidebarViewController? { sut.splitViewItems.first?.viewController as? SidebarViewController }
    private var content: NSViewController? { sut.splitViewItems.count > 1 ? sut.splitViewItems.last?.viewController : nil }

    private var contentPage: SettingViewController.Page? { (content as? SettingViewController)?.page }

    func test_viewDidLoad_showsSidebarAndGeneralSettings() throws {
        XCTAssertEqual(sut.splitViewItems.count, 2)
        let sidebar = try XCTUnwrap(self.sidebar)
        XCTAssertTrue(sidebar.delegate === sut)
        XCTAssertEqual(contentPage, .general)
    }

    func test_onChangeSidebar_eachSettingsItem_showsItsPage_reusingTheSameController() {
        for menu in SidebarMenu.allCases {
            guard let page = menu.settingPage else { continue }
            sut.onChangeSidebar(menu)
            XCTAssertEqual(sut.splitViewItems.count, 2)
            XCTAssertEqual(contentPage, page)
            let shown = content

            sut.onChangeSidebar(.about)
            sut.onChangeSidebar(menu)
            XCTAssertTrue(content === shown, "\(menu) keeps its page, and what was typed in it")
        }
    }

    func test_contentPane_hasFixedSize() throws {
        let view = try XCTUnwrap(content?.view)
        let constants = view.constraints.filter { $0.firstItem === view && $0.secondItem == nil }
        XCTAssertTrue(constants.contains { $0.firstAttribute == .width && $0.constant == 350 })
        XCTAssertTrue(constants.contains { $0.firstAttribute == .height && $0.constant == 560 })
        XCTAssertFalse(view.translatesAutoresizingMaskIntoConstraints)
    }

    func test_onChangeSidebar_about_replacesContentWithAbout() {
        sut.onChangeSidebar(.about)
        XCTAssertEqual(sut.splitViewItems.count, 2)
        XCTAssertTrue(content is AboutViewController)

        sut.onChangeSidebar(.general)
        XCTAssertEqual(sut.splitViewItems.count, 2)
        XCTAssertEqual(contentPage, .general)
    }

    func test_onChangeSidebar_close_requestsCloseAndResetsToGeneralSettings() {
        var closes = 0
        sut.closeRequested.value(self) { closes += 1 }
        sut.onChangeSidebar(.shortcuts)

        sut.onChangeSidebar(.close)

        XCTAssertEqual(closes, 1)
        XCTAssertEqual(sut.splitViewItems.count, 2)
        XCTAssertEqual(contentPage, .general)
        XCTAssertEqual(sidebar?.sidebar.selectedRow, 0)
    }
}
