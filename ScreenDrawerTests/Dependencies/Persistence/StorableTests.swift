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

final class StorableTests: XCTestCase {

    private let keys = ["qd.test.a.string", "qd.test.a.bool", "qd.test.a.int", "qd.test.a.float",
                        "qd.test.a.data", "qd.test.a.array"]
    private var sandbox: PersistenceSandbox!

    override func setUp() {
        sandbox = PersistenceSandbox(keys: keys)
    }

    override func tearDown() {
        sandbox.restore()
    }

    func test_string_roundTrip_writesUnderKey() {
        var storable: Storable<String> = "qd.test.a.string"
        XCTAssertNil(storable.value)
        storable.value = "hello"
        XCTAssertEqual(storable.value, "hello")
        XCTAssertEqual(UserDefaults.standard.string(forKey: "qd.test.a.string"), "hello")
    }

    func test_bool_roundTrip() {
        var storable: Storable<Bool> = "qd.test.a.bool"
        storable.value = true
        XCTAssertEqual(storable.value, true)
        storable.value = false
        XCTAssertEqual(storable.value, false)
    }

    func test_int_roundTrip() {
        var storable: Storable<Int> = "qd.test.a.int"
        storable.value = 42
        XCTAssertEqual(storable.value, 42)
    }

    func test_cgFloat_roundTrip() {
        var storable: Storable<CGFloat> = "qd.test.a.float"
        storable.value = 2.5
        XCTAssertEqual(storable.value, 2.5)
    }

    func test_data_roundTrip() {
        var storable: Storable<Data> = "qd.test.a.data"
        storable.value = Data([1, 2, 3])
        XCTAssertEqual(storable.value, Data([1, 2, 3]))
    }

    func test_array_roundTrip_storedAsJSONData() {
        var storable: Storable<[String]> = "qd.test.a.array"
        storable.value = ["a", "b"]
        XCTAssertEqual(storable.value, ["a", "b"])
        let raw = UserDefaults.standard.data(forKey: "qd.test.a.array")
        XCTAssertEqual(raw.flatMap { String(data: $0, encoding: .utf8) }, #"["a","b"]"#)
    }

    func test_array_emptyRoundTrip() {
        var storable: Storable<[Int]> = "qd.test.a.array"
        storable.value = []
        XCTAssertEqual(storable.value, [])
    }

    func test_array_nonJSONElements_storesNothing() {
        var storable: Storable<[NSObject]> = "qd.test.a.array"
        storable.value = [NSObject()]
        XCTAssertNil(UserDefaults.standard.object(forKey: "qd.test.a.array"))
        XCTAssertNil(storable.value)
    }

    func test_array_dataThatIsNotJSON_readsNil() {
        UserDefaults.standard.set(Data([0xFF, 0x00]), forKey: "qd.test.a.array")
        let storable: Storable<[String]> = "qd.test.a.array"
        XCTAssertNil(storable.value)
    }

    func test_array_jsonOfOtherElementType_readsNil() {
        UserDefaults.standard.set(Data(#"[1,2]"#.utf8), forKey: "qd.test.a.array")
        let storable: Storable<[String]> = "qd.test.a.array"
        XCTAssertNil(storable.value)
    }

    func test_wrongStoredType_readsNil() {
        UserDefaults.standard.set("not a number", forKey: "qd.test.a.int")
        let storable: Storable<Int> = "qd.test.a.int"
        XCTAssertNil(storable.value)
    }

    func test_setNil_removesValue() {
        var storable: Storable<String> = "qd.test.a.string"
        storable.value = "x"
        storable.value = nil
        XCTAssertNil(storable.value)
        XCTAssertNil(UserDefaults.standard.object(forKey: "qd.test.a.string"))
    }

    func test_unicodeScalarAndGraphemeLiteralInits_useTheGivenKey() {
        var scalar = Storable<Int>(unicodeScalarLiteral: "qd.test.a.int")
        scalar.value = 5
        let grapheme = Storable<Int>(extendedGraphemeClusterLiteral: "qd.test.a.int")
        XCTAssertEqual(grapheme.value, 5)
    }

    func test_storedAsSelf_primitiveConversions_areIdentity() {
        XCTAssertEqual("s".toPrimitive(), "s")
        XCTAssertEqual(String.from(primitive: "s"), "s")
        XCTAssertEqual(7.toPrimitive(), 7)
    }
}
