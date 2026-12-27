import Foundation

/// Builds the Messages API requests: lookups and the model list.
internal struct ClaudeRequestBuilder: Sendable {
    internal let configuration: ClaudeConfiguration

    internal func request(for query: ProviderQuery, model: String, apiKey: String) throws(LookupError) -> URLRequest {
        var request = try self.request(to: self.configuration.endpoint, apiKey: apiKey)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try self.body(for: query, model: model).data()
        return request
    }

    internal func modelsRequest(apiKey: String) throws(LookupError) -> URLRequest {
        return try self.request(to: self.configuration.modelsEndpoint, apiKey: apiKey)
    }

    internal func body(for query: ProviderQuery, model: String) throws(LookupError) -> JSONValue {
        return .object([
            "model": .string(model),
            "max_tokens": .integer(self.configuration.maxTokens),
            "stream": .bool(true),
            "output_config": .object([
                "effort": .string((query.effort ?? self.configuration.effort).rawValue),
                "format": .object(["type": .string("json_schema"), "schema": AnswerSchema.schema(for: query.tasks, textKind: query.textKind)])
            ]),
            "system": .string(LookupPrompt.system),
            "messages": .array([.object(["role": .string("user"), "content": .string(try LookupMessage.content(for: query))])])
        ])
    }

    private func request(to endpoint: String, apiKey: String) throws(LookupError) -> URLRequest {
        guard let url = URL(string: endpoint) else {
            throw LookupError.requestFailed
        }
        var request = URLRequest(url: url, timeoutInterval: self.configuration.timeout)
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(self.configuration.apiVersion, forHTTPHeaderField: "anthropic-version")
        return request
    }
}
