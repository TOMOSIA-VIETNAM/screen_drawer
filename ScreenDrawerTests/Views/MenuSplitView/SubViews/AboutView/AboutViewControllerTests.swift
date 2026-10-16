//
//  AboutViewControllerTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class AboutViewControllerTests: XCTestCase {

    private func labels(of controller: AboutViewController) -> [String] {
        fDescendants(of: controller.view, NSTextField.self).map { $0.stringValue }
    }

    func test_loadView_isPreferencesPanel() {
        let controller = AboutViewController()
        let box = controller.view as? NSBox
        XCTAssertEqual(box?.boxType, .custom)
        XCTAssertEqual(box?.appearance?.name, .aqua)
    }

    func test_loadView_showsNameVersionDescriptionAndCopyrightFromBundle() {
        let controller = AboutViewController()
        controller.infoDictionary = [
            "CFBundleName": "Screen Draw Test",
            "CFBundleShortVersionString": "2.0",
            "CFBundleVersion": "42",
            "NSHumanReadableCopyright": "Copyright TOMOSIA",
        ]

        XCTAssertEqual(labels(of: controller), [
            "Screen Draw Test",
            Copy("about.version", "2.0", "42"),
            Copy("about.description"),
            "Copyright TOMOSIA",
        ])
    }

    func test_loadView_missingInfo_usesDefaults() {
        let controller = AboutViewController()
        controller.infoDictionary = nil
        XCTAssertEqual(labels(of: controller), ["Screen Draw", Copy("about.version", "", ""), Copy("about.description"), ""])
    }

    func test_infoDictionary_defaultsToMainBundle() {
        let controller = AboutViewController()
        XCTAssertEqual(controller.infoDictionary?["CFBundleIdentifier"] as? String,
                       Bundle.main.infoDictionary?["CFBundleIdentifier"] as? String)
    }

    func test_loadView_showsAppIconAt72Points() throws {
        let controller = AboutViewController()
        let icon = try XCTUnwrap(fDescendants(of: controller.view, NSImageView.self).first)
        XCTAssertTrue(icon.image === NSApp.applicationIconImage)
        XCTAssertTrue(icon.constraints.contains { $0.firstAttribute == .width && $0.constant == 72 })
        XCTAssertTrue(icon.constraints.contains { $0.firstAttribute == .height && $0.constant == 72 })
    }
}
