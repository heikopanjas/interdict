/// The JSON schema of Claude's answer, for structured outputs. Each sense carries only the fields of the requested tasks.
internal enum ClaudeSchema {
    internal static func schema(for tasks: Set<LookupTask>) -> JSONValue {
        var senseProperties: [String: JSONValue] = ["sense": Self.stringType]
        var senseRequired: [JSONValue] = [.string("sense")]
        if tasks.contains(.translate) == true {
            senseProperties["translation"] = Self.stringType
            senseRequired.append(.string("translation"))
        }
        if tasks.contains(.define) == true {
            senseProperties["explanation"] = Self.stringType
            senseRequired.append(.string("explanation"))
        }
        let sense = Self.object(properties: senseProperties, required: senseRequired)
        return Self.object(
            properties: [
                "result": .object(["type": .string("string"), "enum": .array([.string("found"), .string("no_match")])]),
                "uncertain": .object(["type": .string("boolean")]),
                "senses": .object(["type": .string("array"), "items": sense])
            ],
            required: [.string("result"), .string("uncertain"), .string("senses")])
    }

    private static let stringType = JSONValue.object(["type": .string("string")])

    private static func object(properties: [String: JSONValue], required: [JSONValue]) -> JSONValue {
        return .object([
            "type": .string("object"),
            "properties": .object(properties),
            "required": .array(required),
            "additionalProperties": .bool(false)
        ])
    }
}
