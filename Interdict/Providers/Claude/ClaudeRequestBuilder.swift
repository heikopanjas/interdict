import Foundation

/// Builds the Messages API request for a lookup query.
internal struct ClaudeRequestBuilder: Sendable {
    internal let configuration: ClaudeConfiguration

    internal func request(for query: ProviderQuery, apiKey: String) throws(LookupError) -> URLRequest {
        guard let url = URL(string: self.configuration.endpoint) else {
            throw LookupError.requestFailed
        }
        var request = URLRequest(url: url, timeoutInterval: self.configuration.timeout)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(self.configuration.apiVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try self.body(for: query).data()
        return request
    }

    internal func body(for query: ProviderQuery) throws(LookupError) -> JSONValue {
        let lookup = String(decoding: try Self.lookupData(for: query).data(), as: UTF8.self)
        return .object([
            "model": .string(self.configuration.model),
            "max_tokens": .integer(self.configuration.maxTokens),
            "output_config": .object([
                "effort": .string(self.configuration.effort),
                "format": .object(["type": .string("json_schema"), "schema": ClaudeSchema.schema(for: query.tasks, textKind: query.textKind)])
            ]),
            "system": .string(ClaudePrompt.system),
            "messages": .array([.object(["role": .string("user"), "content": .string(lookup)])])
        ])
    }

    /// The lookup as a JSON object. JSON encoding escapes the user's text, so it cannot break out of its field.
    internal static func lookupData(for query: ProviderQuery) -> JSONValue {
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
