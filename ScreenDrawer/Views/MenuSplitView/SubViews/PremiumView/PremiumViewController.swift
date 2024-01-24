//
//  PremiumViewController.swift
//  ScreenDrawer
//
//  Created by kii on 02/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa
import Combine
class PremiumViewController: NSViewController {
    @IBOutlet var purchaseButton: NSButton!

    private var viewModel = PremiumViewModel()
    private var cancellables = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        viewModel.$price
            .receive(on: DispatchQueue.main)
            .map { $0 ?? "-" }
            .assign(to: \.title, on: purchaseButton)
            .store(in: &cancellables)

        viewModel.$isPurchasing
            .receive(on: DispatchQueue.main)
            .map { !$0 }
            .assign(to: \.isEnabled, on: purchaseButton)
            .store(in: &cancellables)

        InAppPurchaseManager.shared.$productId
            .receive(on: DispatchQueue.main)
            .compactMap { $0 }
            .map { !$0.isEmpty }
            .filter { $0 }
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.purchaseButton.title = "You are subscribed"
                self.purchaseButton.isEnabled = false
            }
            .store(in: &cancellables)
    }

    @IBAction func onTapResotre(_ sender: Any) {
    }

    @IBAction func onTapPurchase(_ sender: Any) {
        viewModel.purchaseActionSubject.send()
    }
}
