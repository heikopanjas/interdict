import Foundation

/// The Mistral chat completions API, with structured output through `response_format`.
internal struct MistralAPI: ModelAPI {
    internal let configuration: MistralConfiguration

    internal var providerID: ProviderID {
        return .mistral
    }

    internal var defaultModel: String {
        return ""
    }

    internal var maximumTextLength: Int {
        return self.configuration.maximumTextLength
    }

    internal func keyProblem(for key: String) -> LookupError? {
        return nil
    }

    internal func lookupRequest(for query: ProviderQuery, model: String, apiKey: String) throws(LookupError) -> URLRequest {
        let body = JSONValue.object([
            "model": .string(model),
            "messages": .array([
                .object(["role": .string("system"), "content": .string(LookupPrompt.system)]),
                .object(["role": .string("user"), "content": .string(try LookupMessage.content(for: query))])
            ]),
            "response_format": .object([
                "type": .string("json_schema"),
                "json_schema": .object([
                    "name": .string("lookup"), "strict": .bool(true), "schema": AnswerSchema.schema(for: query.tasks, textKind: query.textKind)
                ])
            ]),
            "max_tokens": .integer(self.configuration.maxTokens)
        ])
        return try BearerRequest.post(to: self.configuration.endpoint, apiKey: apiKey, timeout: self.configuration.timeout, body: body)
    }

    internal func outcome(from data: Data, query: ProviderQuery) throws(LookupError) -> ProviderOutcome {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response: MistralResponse
        do {
            response = try decoder.decode(MistralResponse.self, from: data)
        }
        catch {
            DiagnosticLog.providers.error("Mistral response: not decodable, \(data.count, privacy: .public) bytes")
            throw LookupError.unusableResponse
        }
        guard let choice = response.choices.first else {
            throw LookupError.unusableResponse
        }
        DiagnosticLog.providers.notice("Mistral response: finish reason \(choice.finishReason ?? "none", privacy: .public)")
        if choice.finishReason == "length" || choice.finishReason == "model_length" {
            throw LookupError.answerTooLong
        }
        guard choice.finishReason == "stop" else {
            throw LookupError.unusableResponse
        }
        guard let text = choice.message.content else {
            throw LookupError.unusableResponse
        }
        return try AnswerParser.outcome(fromAnswerText: text, query: query)
    }

    internal func error(status: Int, body: Data, retryAfter: String?) -> LookupError {
        return BearerAPIErrorMapper.error(status: status, body: body, retryAfter: retryAfter)
    }

    internal func modelsRequest(apiKey: String) throws(LookupError) -> URLRequest {
        return try BearerRequest.request(to: self.configuration.modelsEndpoint, apiKey: apiKey, timeout: self.configuration.timeout)
    }

    /// Current chat models by name, one entry per model. Of a model's aliases, the "-latest" one is kept, so the choice follows
    /// Mistral's updates.
    internal func models(from data: Data) throws(LookupError) -> [ModelInfo] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response: MistralModelsResponse
        do {
            response = try decoder.decode(MistralModelsResponse.self, from: data)
        }
        catch {
            throw LookupError.unusableResponse
        }
        let candidates = response.data.filter(\.isSuitable).sorted { Self.rank($0.id) < Self.rank($1.id) }
        var kept: [MistralModelsResponse.Model] = []
        var seen: Set<String> = []
        for model in candidates where seen.contains(model.id) == false {
            kept.append(model)
            seen.insert(model.id)
            seen.formUnion(model.aliases ?? [])
        }
        return kept.sorted { $0.id < $1.id }.map { ModelInfo(id: $0.id, name: $0.id) }
    }

    /// Sorts "-latest" aliases before the dated names they stand for.
    private static func rank(_ id: String) -> String {
        return (id.hasSuffix("-latest") == true) ? "0\(id)" : "1\(id)"
    }
}
