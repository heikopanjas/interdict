/// The lookup as the JSON object the model receives as its user message. JSON encoding escapes the user's text, so it cannot
/// break out of its field.
internal enum LookupMessage {
    internal static func content(for query: ProviderQuery) throws(LookupError) -> String {
        return String(decoding: try Self.object(for: query).data(), as: UTF8.self)
    }

    internal static func object(for query: ProviderQuery) -> JSONValue {
        var tasks: [JSONValue] = []
        if query.tasks.contains(.translate) == true {
            tasks.append(.string("translate"))
        }
        if query.tasks.contains(.define) == true {
            tasks.append(.string("define"))
        }
        var lookup: [String: JSONValue] = [
            "text": .string(query.text),
            "text_kind": .string(query.textKind.rawValue),
            "source_language": .string(query.sourceLanguage.rawValue),
            "tasks": .array(tasks),
            "translation_language": .string(query.translationLanguage.rawValue),
            "explanation_language": .string(query.explanationLanguage.rawValue)
        ]
        if let context = query.context {
            lookup["context"] = .string(context)
        }
        return .object(lookup)
    }
}
