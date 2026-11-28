import Foundation

/// Translates and explains through the Claude Messages API. Both tasks share one request when both are asked for.
internal struct ClaudeProvider: LookupProvider {
    internal let keychain: KeychainStore
    internal let http: any HTTPClient
    internal let configuration: ClaudeConfiguration

    internal var id: ProviderID {
        return .claude
    }

    internal var capabilities: ProviderCapabilities {
        return ProviderCapabilities(canTranslate: true, canDefine: true, supportsCombinedLookup: true, supportsContext: true)
    }

    internal func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome {
        if query.text.count > self.configuration.maximumTextLength {
            throw LookupError.textTooLong(limit: self.configuration.maximumTextLength)
        }
        let apiKey = try self.apiKey()
        let request = try ClaudeRequestBuilder(configuration: self.configuration).request(for: query, apiKey: apiKey)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await self.http.data(for: request, delegate: nil)
        }
        catch {
            // Cancellation also lands here. The coordinator drops results of cancelled lookups, so it is never shown.
            throw LookupError.networkUnavailable
        }
        guard let httpResponse = response as? HTTPURLResponse else {
            throw LookupError.unusableResponse
        }
        guard httpResponse.statusCode == 200 else {
            throw ClaudeErrorMapper.error(
                status: httpResponse.statusCode, body: data, retryAfter: httpResponse.value(forHTTPHeaderField: "retry-after"))
        }
        return try ClaudeResponseParser.outcome(from: data, query: query)
    }

    private func apiKey() throws(LookupError) -> String {
        let storedKey: String?
        do {
            storedKey = try self.keychain.readKey()
        }
        catch {
            throw LookupError.keychainUnavailable
        }
        guard let key = storedKey else {
            throw LookupError.missingAPIKey
        }
        if key.isEmpty == true {
            throw LookupError.missingAPIKey
        }
        if APIKeyFormat.isSubscriptionToken(key) == true {
            throw LookupError.subscriptionTokenNotSupported
        }
        return key
    }
}
