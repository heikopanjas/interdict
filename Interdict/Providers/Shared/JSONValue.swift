import Foundation

/// A JSON value, used to build request bodies and schemas without untyped dictionaries.
internal indirect enum JSONValue: Equatable, Sendable {
    case string(String)
    case integer(Int)
    case number(Double)
    case bool(Bool)
    case array([JSONValue])
    /// An object whose members are written sorted by key, so equal values always encode to the same bytes.
    case object([String: JSONValue])
    /// An object whose members are written in the given order. Models fill in an answer in the order of its schema.
    case orderedObject([JSONMember])

    /// Encodes the value. Only a value that JSON cannot express, such as NaN, fails.
    internal func data() throws(LookupError) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        var data = Data()
        do {
            try self.write(to: &data, encoder: encoder)
        }
        catch {
            throw LookupError.requestFailed
        }
        return data
    }

    /// `JSONEncoder` guarantees no member order of its own choosing, so it encodes only the scalars.
    private func write(to data: inout Data, encoder: JSONEncoder) throws {
        switch self {
            case .string(let value):
                data.append(try encoder.encode(value))
            case .integer(let value):
                data.append(try encoder.encode(value))
            case .number(let value):
                data.append(try encoder.encode(value))
            case .bool(let value):
                data.append(try encoder.encode(value))
            case .array(let values):
                data.append(UInt8(ascii: "["))
                for (index, value) in values.enumerated() {
                    if index > 0 {
                        data.append(UInt8(ascii: ","))
                    }
                    try value.write(to: &data, encoder: encoder)
                }
                data.append(UInt8(ascii: "]"))
            case .object(let members):
                let sorted = members.sorted { $0.key < $1.key }.map { JSONMember(key: $0.key, value: $0.value) }
                try JSONValue.orderedObject(sorted).write(to: &data, encoder: encoder)
            case .orderedObject(let members):
                data.append(UInt8(ascii: "{"))
                for (index, member) in members.enumerated() {
                    if index > 0 {
                        data.append(UInt8(ascii: ","))
                    }
                    data.append(try encoder.encode(member.key))
                    data.append(UInt8(ascii: ":"))
                    try member.value.write(to: &data, encoder: encoder)
                }
                data.append(UInt8(ascii: "}"))
        }
    }
}
