//
//  PremiumViewControllerTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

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
