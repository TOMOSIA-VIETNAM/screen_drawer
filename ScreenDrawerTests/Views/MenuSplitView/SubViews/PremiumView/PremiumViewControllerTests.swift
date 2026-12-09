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

final class PremiumViewControllerTests: XCTestCase {

    private func buttons(of controller: PremiumViewController, action: Selector) -> [NSButton] {
        fDescendants(of: controller.view, NSButton.self).filter { $0.action == action && $0.target === controller }
    }

    func test_viewDidLoad_showsPrice() {
        let controller = PremiumViewController()
        _ = controller.view
        XCTAssertEqual(controller.purchaseButton.title, "120.000 VND")
    }

    func test_nib_wiresPurchaseAndRestoreButtons() {
        let controller = PremiumViewController()
        _ = controller.view
        XCTAssertEqual(buttons(of: controller, action: #selector(PremiumViewController.onTapPurchase(_:))).count, 1)
        XCTAssertEqual(buttons(of: controller, action: #selector(PremiumViewController.onTapResotre(_:))).count, 1)
    }

    func test_tapActions_areNotImplementedYetAndChangeNothing() {
        let controller = PremiumViewController()
        _ = controller.view
        controller.onTapPurchase(controller.purchaseButton as Any)
        controller.onTapResotre(controller.purchaseButton as Any)
        XCTAssertEqual(controller.purchaseButton.title, "120.000 VND")
    }
}
