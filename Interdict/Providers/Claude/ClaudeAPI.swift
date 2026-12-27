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

    internal func outcome(from data: Data, query: ProviderQuery) throws(LookupError) -> ProviderOutcome {
        return try ClaudeResponseParser.outcome(from: data, query: query)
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
