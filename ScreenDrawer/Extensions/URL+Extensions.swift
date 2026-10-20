//
//  URL+Extensions.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 9/4/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Foundation

extension URL {

    var pathByAddingTildeIfPossible: String {

        // `path` is already percent-decoded (spaces, accents, CJK...)
        var components = path
            .components(separatedBy: "/")
            .filter({ !$0.isEmpty })

        if components.first == "Users" && components.count >= 2 {
            components.removeFirst(2)
            return "~/" + components.joined(separator: "/")
        } else {
            return "/" + components.joined(separator: "/")
        }
    }

}

extension URL: ExpressibleByStringLiteral {

    public typealias StringLiteralType = String

    public init(stringLiteral value: StringLiteralType) {
        self.init(string: value)!
    }

}
