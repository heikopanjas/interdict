import Foundation

/// A JSON value, used to build request bodies and schemas without untyped dictionaries.
internal indirect enum JSONValue: Encodable, Equatable, Sendable {
    case string(String)
    case integer(Int)
    case number(Double)
    case bool(Bool)
    case array([JSONValue])
    case object([String: JSONValue])

    internal func encode(to encoder: any Encoder) throws {
        switch self {
            case .string(let value):
                var container = encoder.singleValueContainer()
                try container.encode(value)
            case .integer(let value):
                var container = encoder.singleValueContainer()
                try container.encode(value)
            case .number(let value):
                var container = encoder.singleValueContainer()
                try container.encode(value)
            case .bool(let value):
                var container = encoder.singleValueContainer()
                try container.encode(value)
            case .array(let values):
                var container = encoder.unkeyedContainer()
                for value in values {
                    try container.encode(value)
                }
            case .object(let members):
                var container = encoder.container(keyedBy: JSONKey.self)
                for (key, value) in members {
                    try container.encode(value, forKey: JSONKey(stringValue: key))
                }
        }
    }

    /// Encodes the value with sorted keys. Only a value that JSON cannot express, such as NaN, fails.
    internal func data() throws(LookupError) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        do {
            return try encoder.encode(self)
        }
        catch {
            throw LookupError.requestFailed
        }
    }
}
