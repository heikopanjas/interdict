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
            "max_output_tokens": .integer(self.configuration.maxOutputTokens)
        ]
        if Self.reasonsByDefault(model) == true {
            body["reasoning"] = .object(["effort": .string(self.configuration.effort)])
        }
        return try BearerRequest.post(to: self.configuration.endpoint, apiKey: apiKey, timeout: self.configuration.timeout, body: .object(body))
    }

    internal func outcome(from data: Data, query: ProviderQuery) throws(LookupError) -> ProviderOutcome {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response: OpenAIResponse
        do {
            response = try decoder.decode(OpenAIResponse.self, from: data)
        }
        catch {
            DiagnosticLog.providers.error("OpenAI response: not decodable, \(data.count, privacy: .public) bytes")
            throw LookupError.unusableResponse
        }
        DiagnosticLog.providers.notice("OpenAI response: \(response.diagnosticSummary, privacy: .public)")
        // Reasoning items come before the message, so the answer is in the message item, wherever it is.
        let contents = response.output.filter { $0.type == "message" }.flatMap { $0.content ?? [] }
        if contents.contains(where: { $0.refusal != nil }) == true {
            throw LookupError.refused
        }
        if response.status == "incomplete" {
            throw (response.incompleteDetails?.reason == "max_output_tokens") ? LookupError.answerTooLong : LookupError.refused
        }
        guard response.status == "completed" else {
            throw LookupError.unusableResponse
        }
        guard let text = contents.first(where: { $0.type == "output_text" })?.text else {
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
        return models.sorted { $0.created > $1.created }.map { ModelInfo(id: $0.id, name: $0.id) }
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

    /// Models known to reason at medium effort unless the request says otherwise: o1, o3, o4, GPT-5 with its mini and nano models,
    /// GPT-5.5, GPT-5.6, and GPT-6. The rest get no reasoning settings: GPT-4 models reject them, GPT-5.1 to 5.4 do not reason on
    /// their own, so asking for low effort would slow them down, and an unknown model might reject the effort.
    internal static func reasonsByDefault(_ id: String) -> Bool {
        if id.contains("chat") == true {
            return false
        }
        let families = "^(o[134]|gpt-5\\.[56]|gpt-6)(?![0-9])"
        let firstGPT5 = "^gpt-5(-mini|-nano)?(-[0-9]{4}-[0-9]{2}-[0-9]{2})?$"
        return id.range(of: "\(families)|\(firstGPT5)", options: .regularExpression) != nil
    }

    /// A dated snapshot, such as "gpt-4.1-2025-04-14", whose alias "gpt-4.1" is also listed.
    internal static func isSnapshot(_ id: String, of ids: Set<String>) -> Bool {
        guard let date = id.range(of: "-[0-9]{4}-[0-9]{2}-[0-9]{2}$", options: .regularExpression) else {
            return false
        }
        return ids.contains(String(id[..<date.lowerBound]))
    }
}
