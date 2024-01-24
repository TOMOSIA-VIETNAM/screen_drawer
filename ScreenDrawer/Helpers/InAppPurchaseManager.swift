//
//  InAppPurchaseManager.swift
//  ScreenDrawer
//
//  Created by kii on 24/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Combine
import Foundation
import StoreKit
import SwiftyStoreKit
class InAppPurchaseManager: ObservableObject {
    // Singleton instance
    static let shared = InAppPurchaseManager()

    // Validator for Apple Receipt
    private let appleValidator = AppleReceiptValidator(service: .production, sharedSecret: Constants.appStoreSharedSecret)

    // Published properties
    @Published var productId: String? = Persistence.productId.value {
        didSet {
            Persistence.productId.value = productId
        }
    }

    @Published var isPurchasing = false

    // Computed property to check if a purchase is made
    var isPurchase: Bool {
        return productId != nil
    }

    // Function to check and verify subscription status
    func getSubscriptionStatus() {
        if isPurchase {
            guard let productId = Persistence.productId.value else { return }
            return verifyPurchase(productId: productId)
        }
    }

    // Function to verify a purchase
    func verifyPurchase(productId: String) {
        SwiftyStoreKit.verifyReceipt(using: appleValidator) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case let .success(receipt):
                let purchaseResult = SwiftyStoreKit.verifySubscription(
                    ofType: .autoRenewable,
                    productId: productId,
                    inReceipt: receipt)
                switch purchaseResult {
                case .expired, .notPurchased:
                    self.productId = nil
                default:
                    break
                }
            default:
                break
            }
        }
    }

    // Function to initiate a purchase
    func purchase(type: SubscriptionType) -> AnyPublisher<PurchaseResult, Never> {
        isPurchasing = true
        return Future<PurchaseResult, Never>.init { promise in
            SwiftyStoreKit.purchaseProduct(type.subscriptionId, quantity: 1, atomically: true) { [weak self] result in
                guard let self = self else { return }
                self.isPurchasing = false
                switch result {
                case let .success(product):
                    if product.needsFinishTransaction {
                        SwiftyStoreKit.finishTransaction(product.transaction)
                    }
                    self.productId = product.productId
                    promise(.success(.success))
                case let .error(error):
                    let errorMessage = InAppPurchaseManager.shared.errorMessagePurchase(error: error)
                    promise(.success(.failure(errorMessage)))
                default:
                    break
                }
            }
        }.eraseToAnyPublisher()
    }

    // Function to generate error message for purchase errors
    func errorMessagePurchase(error: SKError) -> String {
        // Switch to handle different error cases
        switch error.code {
        case .unknown:
            return "Unknown error. Please contact support"
        case .clientInvalid:
            return "Not allowed to make the payment"
        case .paymentCancelled: return ""
        case .paymentInvalid:
            return "The purchase identifier was invalid"
        case .paymentNotAllowed:
            return "The device is not allowed to make the payment"
        case .storeProductNotAvailable:
            return "The product is not available in the current storefront"
        case .cloudServicePermissionDenied:
            return "Access to cloud service information is not allowed"
        case .cloudServiceNetworkConnectionFailed:
            return "Could not connect to the network"
        case .cloudServiceRevoked:
            return "User has revoked permission to use this cloud service"
        default:
            return (error as NSError).localizedDescription
        }
    }

    // Function to load product information
    func loadProduct() -> AnyPublisher<ProductResult, Never> {
        return Future<ProductResult, Never>.init { promise in
            SwiftyStoreKit.retrieveProductsInfo([Constants.yearSubscriptionId]) { result in
                if result.retrievedProducts.first != nil {
                    // Generate PremiumModel from retrieved products
                    let premiums: [PremiumModel] = result.retrievedProducts.map({
                        PremiumModel(
                            premiumType: SubscriptionType.convertSubscriptionIdToType(subscriptionId: $0.productIdentifier).subscriptionId,
                            price: $0.localizedPrice,
                            isPurchase: false,
                            expiredDay: "",
                            purchaseResultType: PurchaseResultType.notPurchased
                        )
                    })
                    return promise(.success(.success(premiums)))
                } else if let error = result.error {
                    return promise(.success(.fail(error.localizedDescription)))
                } else {
                    return promise(.success(.fail("Error when fetch subscription. Try again!!")))
                }
            }
        }.eraseToAnyPublisher()
    }

    // Function to complete pending transactions
    func completedTransactions() {
        SwiftyStoreKit.completeTransactions(atomically: true) { purchases in
            for purchase in purchases {
                switch purchase.transaction.transactionState {
                case .purchased, .restored:
                    if purchase.needsFinishTransaction {
                        SwiftyStoreKit.finishTransaction(purchase.transaction)
                    }
                default: break
                }
            }
        }
    }

    // Function to verify and restore purchases
    func verifyRestore(completion: @escaping (ReceiptItem?) -> Void) {
        SwiftyStoreKit.verifyReceipt(using: appleValidator) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case let .success(receipt):
                let purchaseResult = SwiftyStoreKit.verifySubscriptions(
                    ofType: .autoRenewable,
                    productIds: [],
                    inReceipt: receipt
                )
                switch purchaseResult {
                case let .purchased(_, productIds):
                    self.productId = productIds.first?.productId
                    return completion(productIds.first)
                case .expired, .notPurchased:
                    self.productId = nil
                    return completion(nil)
                }
            case .error:
                return completion(nil)
            }
        }
    }

    // Function to restore purchases
    func restorePurchase() -> AnyPublisher<PurchaseResult, Never> {
        return Future<PurchaseResult, Never>.init { promise in
            SwiftyStoreKit.restorePurchases(atomically: true) { [weak self] results in
                guard let self = self else { return }
                if !results.restoreFailedPurchases.isEmpty {
                    return promise(.success(.failure("An error occurred during processing")))
                } else if !results.restoredPurchases.isEmpty {
                    self.verifyRestore { product in
                        guard product != nil else {
                            return promise(.success(.failure("Can’t restore because you don’t buy any subcription or expired.")))
                        }
                        return promise(.success(.success))
                    }
                } else {
                    return promise(.success(.failure("Nothing to Restore")))
                }
            }
        }.eraseToAnyPublisher()
    }
}

enum PurchaseResultType: String, Codable {
    case purchased, expired, notPurchased
}

enum PurchaseResult {
    case success
    case failure(String)
}

enum ProductResult {
    case success([PremiumModel])
    case fail(String)
}

enum SubscriptionType: Codable {
    case year

    var subscriptionId: String {
        switch self {
        case .year:
            return Constants.yearSubscriptionId
        }
    }

    static func convertSubscriptionIdToType(subscriptionId: String) -> SubscriptionType {
        switch subscriptionId {
        case Constants.yearSubscriptionId:
            return .year
        default:
            return .year
        }
    }
}
