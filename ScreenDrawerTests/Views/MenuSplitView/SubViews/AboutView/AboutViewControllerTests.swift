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
