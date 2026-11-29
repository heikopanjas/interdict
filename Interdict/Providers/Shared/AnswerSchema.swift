/// The JSON schema of Claude's answer, for structured outputs. Each sense carries only the fields of the requested tasks, named after
/// what they hold: a term gets a "definition", a passage a "summary". A generic name let Claude put the translation in the wrong field.
internal enum AnswerSchema {
    internal static func schema(for tasks: Set<LookupTask>, textKind: TextKind) -> JSONValue {
        var senseProperties: [String: JSONValue] = ["sense": Self.stringType]
        var senseRequired: [JSONValue] = [.string("sense")]
        if tasks.contains(.translate) == true {
            senseProperties["translation"] = Self.stringType
            senseRequired.append(.string("translation"))
        }
        if tasks.contains(.define) == true {
            let field = Self.definitionField(for: textKind)
            senseProperties[field] = Self.stringType
            senseRequired.append(.string(field))
        }
        let sense = Self.object(properties: senseProperties, required: senseRequired)
        return Self.object(
            properties: [
                "result": .object(["type": .string("string"), "enum": .array([.string("found"), .string("no_match")])]),
                "reliability": .object(["type": .string("integer")]),
                "senses": .object(["type": .string("array"), "items": sense])
            ],
            required: [.string("result"), .string("reliability"), .string("senses")])
    }

    /// The field that holds the definition of a term or the summary of a passage.
    internal static func definitionField(for textKind: TextKind) -> String {
        switch textKind {
            case .term:
                return "definition"
            case .passage:
                return "summary"
        }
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
