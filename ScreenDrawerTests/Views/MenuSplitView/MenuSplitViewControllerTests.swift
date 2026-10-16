//
//  MenuSplitViewControllerTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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

    func test_viewDidLoad_showsSidebarAndSettings() throws {
        XCTAssertEqual(sut.splitViewItems.count, 2)
        let sidebar = try XCTUnwrap(self.sidebar)
        XCTAssertTrue(sidebar.delegate === sut)
        XCTAssertTrue(content is SettingViewController)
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

        sut.onChangeSidebar(.settings)
        XCTAssertEqual(sut.splitViewItems.count, 2)
        XCTAssertTrue(content is SettingViewController)
    }

    func test_onChangeSidebar_close_requestsCloseAndResetsToSettings() {
        var closes = 0
        sut.closeRequested.value(self) { closes += 1 }
        sut.onChangeSidebar(.about)

        sut.onChangeSidebar(.close)

        XCTAssertEqual(closes, 1)
        XCTAssertEqual(sut.splitViewItems.count, 2)
        XCTAssertTrue(content is SettingViewController)
        XCTAssertEqual(sidebar?.sidebar.selectedRow, 0)
    }
}
