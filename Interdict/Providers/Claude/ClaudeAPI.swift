import Foundation

/// The Claude Messages API.
internal struct ClaudeAPI: ModelAPI {
    internal let configuration: ClaudeConfiguration

    internal var providerID: ProviderID {
        return .claude
    }

    internal var defaultModel: String {
        return self.configuration.model
    }

    internal var maximumTextLength: Int {
        return self.configuration.maximumTextLength
    }

    /// Claude subscription tokens look like API keys, but the Messages API refuses them.
    internal func keyProblem(for key: String) -> LookupError? {
        return (APIKeyFormat.isSubscriptionToken(key) == true) ? .subscriptionTokenNotSupported : nil
    }

    internal func lookupRequest(for query: ProviderQuery, model: String, apiKey: String) throws(LookupError) -> URLRequest {
        return try ClaudeRequestBuilder(configuration: self.configuration).request(for: query, model: model, apiKey: apiKey)
    }

    internal func event(from data: Data) throws(LookupError) -> AnswerEvent {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let event = try? decoder.decode(ClaudeStreamEvent.self, from: data) else {
            throw LookupError.unusableResponse
        }
        switch event.type {
            case "content_block_delta":
                // Thinking arrives as other kinds of deltas.
                guard event.delta?.type == "text_delta", let text = event.delta?.text else {
                    return .ignored
                }
                return .text(text)
            case "message_delta":
                guard let stopReason = event.delta?.stopReason else {
                    return .ignored
                }
                return try Self.end(stopReason: stopReason, usage: event.usage)
            case "error":
                // The stream started with status 200, so an error of an unknown type counts as a server error.
                throw ClaudeErrorMapper.error(status: 500, body: data, retryAfter: nil)
            default:
                return .ignored
        }
    }

    private static func end(stopReason: String, usage: TokenUsage?) throws(LookupError) -> AnswerEvent {
        switch stopReason {
            case "end_turn":
                return .completed(usage)
            case "refusal":
                throw LookupError.refused
            case "max_tokens":
                throw LookupError.answerTooLong
            default:
                DiagnosticLog.providers.error("Claude stopped early: \(stopReason, privacy: .public)")
                throw LookupError.unusableResponse
        }
    }

    internal func error(status: Int, body: Data, retryAfter: String?) -> LookupError {
        return ClaudeErrorMapper.error(status: status, body: body, retryAfter: retryAfter)
    }

    internal func modelsRequest(apiKey: String) throws(LookupError) -> URLRequest {
        return try ClaudeRequestBuilder(configuration: self.configuration).modelsRequest(apiKey: apiKey)
    }

    internal func models(from data: Data) throws(LookupError) -> [ModelInfo] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        do {
            let models = try decoder.decode(ClaudeModelsResponse.self, from: data).data.filter(\.isSuitable)
            return models.map { model in
                let effort = EffortSupport(levels: model.effortLevels, recommended: self.configuration.effort)
                return ModelInfo(id: model.id, name: model.displayName, effort: effort)
            }
        }
        catch {
            throw LookupError.unusableResponse
        }
    }
}
