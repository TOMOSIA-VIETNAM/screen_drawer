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

import Foundation

// MARK: - Protocol
protocol StoredObject {
    associatedtype Primitive
    func toPrimitive() -> Primitive?
    static func from(primitive: Primitive) -> Self?
}

// MARK: - Storable Types
extension String: StoredAsSelf  {
    typealias Primitive = String
}

extension Bool: StoredAsSelf  {
    typealias Primitive = Bool
}

extension Int: StoredAsSelf  {
    typealias Primitive = Int
}

extension CGFloat: StoredAsSelf  {
    typealias Primitive = CGFloat
}

extension Data: StoredAsSelf  {
    typealias Primitive = Data
}

extension Array: StoredObject  {
    typealias Primitive = Data

    func toPrimitive() -> Primitive? {
        // `JSONSerialization` raises an Objective-C exception (not a Swift error) for non-JSON elements
        guard JSONSerialization.isValidJSONObject(self) else { return nil }
        return try? JSONSerialization.data(withJSONObject: self, options: [])
    }

    static func from(primitive: Primitive) -> Array<Element>? {
        let dict = try? JSONSerialization.jsonObject(with: primitive, options: [])
        return dict as? Array<Element>
    }
}

// If you want more types:
//extension Int: StoredObject  {
//    typealias Primitive = Int
//}

// MARK: - Boilerplate

protocol StoredAsSelf: StoredObject where Primitive == Self { }

extension StoredAsSelf {
    func toPrimitive() -> Primitive? { return self }
    static func from(primitive: Primitive) -> Primitive? { return primitive }
}

protocol StringLiteralBoilerplate {
    init(stringLiteral value: String)
}

extension StringLiteralBoilerplate {
    typealias StringLiteralType = String

    init(unicodeScalarLiteral value: String) {
        self.init(stringLiteral: value)
    }

    init(extendedGraphemeClusterLiteral value: String) {
        self.init(stringLiteral: value)
    }
}

// MARK: - Implementation
struct Storable<Object>: ExpressibleByStringLiteral, StringLiteralBoilerplate where Object: StoredObject {

    private let key: String
    private let store = UserDefaults.standard

    init(stringLiteral value: String) {
        self.key = value
    }

    var value: Object? {
        set {
            store.set(newValue?.toPrimitive(), forKey: key)
        }
        get {
            guard let p = store.value(forKey: key) as? Object.Primitive else { return nil }
            return Object.from(primitive: p)
        }
    }

}
