//
//  PremiumViewController.swift
//  ScreenDrawer
//
//  Created by kii on 02/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class PremiumViewController: NSViewController {
    @IBOutlet var purchaseButton: NSButton!
    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        purchaseButton.title = "vnd 500.000"
    }

    @IBAction func onTapResotre(_ sender: Any) {
    }

    @IBAction func onTapPurchase(_ sender: Any) {
    }
}
