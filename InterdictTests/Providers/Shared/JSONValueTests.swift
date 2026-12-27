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

    @Test func orderedObjectsKeepTheirOrder() throws {
        let value = JSONValue.orderedObject([
            JSONMember(key: "b", value: .object(["d": .integer(1), "c": .array([])])), JSONMember(key: "a \"quoted\"", value: .string("x\n/"))
        ])
        #expect(String(decoding: try value.data(), as: UTF8.self) == #"{"b":{"c":[],"d":1},"a \"quoted\"":"x\n/"}"#)
    }
}
