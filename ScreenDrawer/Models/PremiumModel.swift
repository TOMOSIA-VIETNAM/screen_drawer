//
//  PremiumModel.swift
//  ScreenDrawer
//
//  Created by kii on 24/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Foundation

// MARK: - PremiumModel

class PremiumModel: Codable {
    var premiumType: String?
    var price: String?
    var isPurchase: Bool?
    var expiredDay: String?
    var purchaseResultType: PurchaseResultType?

    init(premiumType: String? = nil, price: String? = nil, isPurchase: Bool? = nil,
         expiredDay: String? = nil, purchaseResultType: PurchaseResultType? = nil) {
        self.premiumType = premiumType
        self.price = price
        self.isPurchase = isPurchase
        self.expiredDay = expiredDay
        self.purchaseResultType = purchaseResultType
    }

    enum CodingKeys: String, CodingKey {
        case premiumType
        case isPurchase
        case price
        case expiredDay
        case purchaseResultType
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        premiumType = try container.decode(String.self, forKey: .premiumType)
        isPurchase = try container.decode(Bool.self, forKey: .isPurchase)
        price = try container.decode(String.self, forKey: .price)
        expiredDay = try container.decode(String.self, forKey: .expiredDay)
        purchaseResultType = try container.decode(PurchaseResultType.self, forKey: .purchaseResultType)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(premiumType, forKey: .premiumType)
        try container.encode(isPurchase, forKey: .isPurchase)
        try container.encode(price, forKey: .price)
        try container.encode(expiredDay, forKey: .expiredDay)
        try container.encode(purchaseResultType, forKey: .purchaseResultType)
    }
}
