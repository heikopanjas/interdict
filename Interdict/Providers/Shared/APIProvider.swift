import Foundation

/// A provider backed by a model vendor's HTTP API. It translates, defines, and summarizes, in one request when asked to.
internal struct APIProvider: LookupProvider, ModelListing {
    internal let api: any ModelAPI
    internal let keychain: KeychainStore
    internal let http: any HTTPClient

    internal var id: ProviderID {
        return self.api.providerID
    }

    internal var defaultModel: String {
        return self.api.defaultModel
    }

    internal func lookup(_ query: ProviderQuery, onPartial: @Sendable (PartialAnswer) -> Void) async throws(LookupError) -> ProviderOutcome {
        if query.text.count > self.api.maximumTextLength {
            throw LookupError.textTooLong(limit: self.api.maximumTextLength)
        }
        let apiKey = try self.apiKey()
        let model = (query.model.isEmpty == true) ? self.api.defaultModel : query.model
        if model.isEmpty == true {
            throw LookupError.modelNotSelected
        }
        let request = try self.api.lookupRequest(for: query, model: model, apiKey: apiKey)
        let maximumSenses = AnswerParser.maximumSenses(for: query)
        let start = ContinuousClock.now
        var result = "failed"
        defer {
            let elapsed = start.duration(to: ContinuousClock.now).milliseconds
            DiagnosticLog.providers.notice(
                "\(self.id.rawValue, privacy: .public) request: model \(model, privacy: .public), effort \(query.effort?.rawValue ?? "recommended", privacy: .public), \(query.textKind.rawValue, privacy: .public), \(query.text.count, privacy: .public) characters, \(elapsed, privacy: .public) ms, \(result, privacy: .public)"
            )
        }
        let answer = try await AnswerReader(api: self.api, http: self.http).answer(to: request) { text in
            onPartial(PartialAnswer(text: text, maximumSenses: maximumSenses))
        }
        result = TokenUsage.diagnosticSummary(of: answer.usage)
        return try AnswerParser.outcome(fromAnswerText: answer.text, query: query)
    }

    internal func models() async throws(LookupError) -> [ModelInfo] {
        let apiKey = try self.apiKey()
        let data = try await self.send(try self.api.modelsRequest(apiKey: apiKey))
        return try self.api.models(from: data)
    }

    private func send(_ request: URLRequest) async throws(LookupError) -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await self.http.data(for: request, delegate: nil)
        }
        catch {
            throw LookupError.networkUnavailable
        }
        guard let httpResponse = response as? HTTPURLResponse else {
            throw LookupError.unusableResponse
        }
        guard httpResponse.statusCode == 200 else {
            throw self.api.error(status: httpResponse.statusCode, body: data, retryAfter: httpResponse.value(forHTTPHeaderField: "retry-after"))
        }
        return data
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
        if let problem = self.api.keyProblem(for: key) {
            throw problem
        }
        return key
    }
}
