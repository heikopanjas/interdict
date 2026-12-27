/// The JSON schema of the model's answer, for structured outputs. Each sense carries only the fields of the requested tasks, named after
/// what they hold: a term gets a "definition", a passage a "summary". A generic name let Claude put the translation in the wrong field.
///
/// Models write the fields in the order of the schema, so the order decides what the user can read first. The sense label comes first,
/// because it commits the model to a meaning before it translates. The other fields follow in the order the window shows them, and the
/// reliability comes last, when the answer it rates is written.
internal enum AnswerSchema {
    internal static func schema(for tasks: Set<LookupTask>, textKind: TextKind) -> JSONValue {
        let translation = (tasks.contains(.translate) == true) ? ["translation"] : []
        let explanation = (tasks.contains(.define) == true) ? [Self.definitionField(for: textKind)] : []
        let fields = ["sense"] + ((textKind == .term) ? translation + explanation : explanation + translation)
        let sense = Self.object(fields.map { JSONMember(key: $0, value: .object(["type": .string("string")])) })
        return Self.object([
            JSONMember(key: "result", value: .object(["type": .string("string"), "enum": .array([.string("found"), .string("no_match")])])),
            JSONMember(key: "senses", value: .object(["type": .string("array"), "items": sense])),
            JSONMember(key: "reliability", value: .object(["type": .string("integer")]))
        ])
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

    /// An object that requires all its properties, in their order.
    private static func object(_ properties: [JSONMember]) -> JSONValue {
        return .object([
            "type": .string("object"),
            "properties": .orderedObject(properties),
            "required": .array(properties.map { .string($0.key) }),
            "additionalProperties": .bool(false)
        ])
    }
}
