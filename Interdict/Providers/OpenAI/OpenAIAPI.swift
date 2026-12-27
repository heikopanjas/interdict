import Foundation

/// The OpenAI Responses API, with structured output through `text.format`.
internal struct OpenAIAPI: ModelAPI {
    /// Variants that do not suit a quick structured text answer: speech, image, search, and tool models, and pro models that take
    /// minutes per answer.
    internal static let excludedModelWords = [
        "audio", "realtime", "transcribe", "tts", "image", "search", "embedding", "instruct", "moderation", "deep-research", "computer-use",
        "-pro"
    ]
    /// Models of a suitable family that predate structured outputs.
    internal static let excludedModels = ["o1-mini", "o1-preview", "gpt-4o-2024-05-13"]

    internal let configuration: OpenAIConfiguration

    internal var providerID: ProviderID {
        return .openAI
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
        var body: [String: JSONValue] = [
            "model": .string(model),
            "instructions": .string(LookupPrompt.system),
            "input": .string(try LookupMessage.content(for: query)),
            "text": .object([
                "format": .object([
                    "type": .string("json_schema"), "name": .string("lookup"), "strict": .bool(true),
                    "schema": AnswerSchema.schema(for: query.tasks, textKind: query.textKind)
                ])
            ]),
            "max_output_tokens": .integer(self.configuration.maxOutputTokens),
            "stream": .bool(true)
        ]
        if let effort = query.effort ?? OpenAIEffortTable.support(for: model).recommended {
            body["reasoning"] = .object(["effort": .string(effort.rawValue)])
        }
        return try BearerRequest.post(to: self.configuration.endpoint, apiKey: apiKey, timeout: self.configuration.timeout, body: .object(body))
    }

    internal func event(from data: Data) throws(LookupError) -> AnswerEvent {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let event = try? decoder.decode(OpenAIStreamEvent.self, from: data) else {
            throw LookupError.unusableResponse
        }
        switch event.type {
            case "response.output_text.delta":
                return .text(event.delta ?? "")
            case "response.refusal.delta":
                throw LookupError.refused
            case "response.completed":
                return .completed(event.response?.usage)
            case "response.incomplete":
                throw (event.response?.incompleteDetails?.reason == "max_output_tokens") ? LookupError.answerTooLong : LookupError.refused
            case "response.failed":
                throw Self.streamError(code: event.response?.error?.code)
            case "error":
                throw Self.streamError(code: event.code)
            default:
                return .ignored
        }
    }

    /// Maps an error reported after the stream started with status 200.
    private static func streamError(code: String?) -> LookupError {
        DiagnosticLog.providers.error("OpenAI stream failed: \(code ?? "no code", privacy: .public)")
        switch code {
            case "insufficient_quota":
                return .usageLimitReached
            case "rate_limit_exceeded":
                return .rateLimited(retryAfter: nil)
            case "server_error":
                return .temporarilyUnavailable
            default:
                return .unusableResponse
        }
    }

    internal func error(status: Int, body: Data, retryAfter: String?) -> LookupError {
        return BearerAPIErrorMapper.error(status: status, body: body, retryAfter: retryAfter)
    }

    internal func modelsRequest(apiKey: String) throws(LookupError) -> URLRequest {
        return try BearerRequest.request(to: self.configuration.modelsEndpoint, apiKey: apiKey, timeout: self.configuration.timeout)
    }

    /// Models that support structured outputs through the Responses API, newest first. A dated snapshot is hidden when its alias
    /// is listed.
    internal func models(from data: Data) throws(LookupError) -> [ModelInfo] {
        let response: OpenAIModelsResponse
        do {
            response = try JSONDecoder().decode(OpenAIModelsResponse.self, from: data)
        }
        catch {
            throw LookupError.unusableResponse
        }
        let ids = Set(response.data.map(\.id))
        let models = response.data.filter { Self.isSuitable($0.id) == true && Self.isSnapshot($0.id, of: ids) == false }
        return models.sorted { $0.created > $1.created }.map { ModelInfo(id: $0.id, name: $0.id, effort: OpenAIEffortTable.support(for: $0.id)) }
    }

    /// GPT-4o, GPT-4.1, GPT-5 and later, and the o-series reasoning models answer with structured outputs.
    internal static func isSuitable(_ id: String) -> Bool {
        if id.range(of: "^(gpt-(4o|4\\.1|[5-9]|[1-9][0-9])|o[1-9])", options: .regularExpression) == nil {
            return false
        }
        if Self.excludedModels.contains(id) == true {
            return false
        }
        return Self.excludedModelWords.contains { id.contains($0) } == false
    }

    /// A dated snapshot, such as "gpt-4.1-2025-04-14", whose alias "gpt-4.1" is also listed.
    internal static func isSnapshot(_ id: String, of ids: Set<String>) -> Bool {
        guard let date = id.range(of: "-[0-9]{4}-[0-9]{2}-[0-9]{2}$", options: .regularExpression) else {
            return false
        }
        return ids.contains(String(id[..<date.lowerBound]))
    }
}
