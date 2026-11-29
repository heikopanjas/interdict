import Foundation
import Testing

@testable import Interdict

struct JSONValueTests {
    @Test func everyCaseEncodesWithSortedKeys() throws {
        let value = JSONValue.object([
            "b": .array([.string("x"), .integer(2), .number(1.5), .bool(true)]),
            "a": .object(["url": .string("https://example.com/a")])
        ])
        let text = String(decoding: try value.data(), as: UTF8.self)
        #expect(text == #"{"a":{"url":"https://example.com/a"},"b":["x",2,1.5,true]}"#)
    }

    @Test func valuesJSONCannotExpressFail() {
        #expect(throws: LookupError.requestFailed) {
            try JSONValue.array([.number(.nan)]).data()
        }
    }

    @Test func keysAreNamesOnly() {
        #expect(JSONKey(stringValue: "text").intValue == nil)
        #expect(JSONKey(intValue: 1) == nil)
    }
}
