//
//  PremiumViewModel.swift
//  ScreenDrawer
//
//  Created by kii on 24/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Combine
import Foundation

class PremiumViewModel: ObservableObject {
    private var cancellables = Set<AnyCancellable>()

    @Published var isPurchasing: Bool = false
    @Published var price: String?
    var product: PremiumModel?
    var purchaseActionSubject = PassthroughSubject<Void, Never>()
    init() {
        getListProduct()
        binding()
    }

    func binding() {
        purchaseActionSubject
            .flatMap { InAppPurchaseManager.shared.purchase(type: .year) }
            .receive(on: DispatchQueue.main)
            .sink { result in
                switch result {
                case .success:
                    print("Premium Success")
                case let .failure(error):
                    print(error)
                }
            }
            .store(in: &cancellables)

        InAppPurchaseManager.shared.$isPurchasing
            .assign(to: &$isPurchasing)
    }

    private func getListProduct() {
        InAppPurchaseManager.shared.loadProduct()
            .filter { _ in !InAppPurchaseManager.shared.isPurchase }
            .sink { [weak self] result in
                guard let self = self else { return }
                switch result {
                case let .success(data):
                    let model = data.first
                    self.price = model?.price
                    self.product = model
                case let .fail(error):
                    print(error)
                }
            }
            .store(in: &cancellables)
    }
}
