import XCTest
@testable import Anthropic

final class AnyJSONValueEncodingTests: XCTestCase {

    private func json(_ value: Any) throws -> String {
        let data = try JSONEncoder.sortedForTests.encode(AnyJSONValue(value))
        return String(decoding: data, as: UTF8.self)
    }

    /// Only `[String: AnyJSONValue]` and `[AnyJSONValue]` were handled; the ordinary collections a
    /// caller writes a tool input with fell through to `null`, with no error.
    func testOrdinaryCollectionsAreEncodedNotNulled() throws {
        XCTAssertEqual(try json(["a": "b"] as [String: String]), #"{"a":"b"}"#)
        XCTAssertEqual(try json([1, 2, 3] as [Int]), "[1,2,3]")
        XCTAssertEqual(try json(["list": [true, false], "n": 1.5, "nested": ["k": "v"]] as [String: Any]),
                       #"{"list":[true,false],"n":1.5,"nested":{"k":"v"}}"#)
        XCTAssertEqual(try json(["x", 2, NSNull()] as [Any]), #"["x",2,null]"#)
    }

    func testOtherNumberTypesAreEncoded() throws {
        XCTAssertEqual(try json(Int64(9_000_000_000)), "9000000000")
        XCTAssertEqual(try json(UInt8(7)), "7")
        XCTAssertEqual(try json(Float(0.5)), "0.5")
    }

    func testAValueThatCannotBeEncodedThrowsInsteadOfBecomingNull() {
        struct NotJSON {}
        XCTAssertThrowsError(try json(NotJSON()))
        XCTAssertThrowsError(try json(["ok": 1, "bad": NotJSON()] as [String: Any]))
    }

    func testCollectionsCompareByContent() {
        XCTAssertEqual(AnyJSONValue(["a": 1] as [String: Any]), AnyJSONValue(["a": 1] as [String: Any]))
        XCTAssertNotEqual(AnyJSONValue([1, 2] as [Any]), AnyJSONValue([1, 3] as [Any]))
    }

    func testADecodedValueEncodesBackUnchanged() throws {
        let text = #"{"a":[1,"x",null,{"b":true}]}"#
        let value = try JSONDecoder().decode(AnyJSONValue.self, from: Data(text.utf8))
        XCTAssertEqual(try JSONEncoder.sortedForTests.encode(value), Data(text.utf8))
    }
}

private extension JSONEncoder {
    static var sortedForTests: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return e
    }
}
