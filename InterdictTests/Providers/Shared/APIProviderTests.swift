import Foundation
import Security
import Synchronization
import Testing

@testable import Interdict

struct APIProviderTests {
    static let query = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: nil, sourceLanguage: .automatic, translationLanguage: .german,
        explanationLanguage: .german)
    static let claudeModels = Data(
        #"{"data":[{"id":"claude-haiku-5-5","display_name":"Claude Haiku 5.5","capabilities":{"structured_outputs":{"supported":true},"effort":{"supported":true,"low":{"supported":true}}}}]}"#
            .utf8)
    let keychain = SecItemFake()

    func provider(_ http: HTTPClientStub, api: any ModelAPI = ClaudeAPI(configuration: .standard)) -> APIProvider {
        return APIProvider(api: api, keychain: KeychainStore(api: self.keychain.api, configuration: .claudeAPIKey), http: http)
    }

    func storeKey(_ key: String) {
        self.keychain.copyStatus = errSecSuccess
        self.keychain.copyResult = Data(key.utf8) as CFData
    }

    static func query(model: String, text: String = "yield") -> ProviderQuery {
        var query = ProviderQuery(
            tasks: [.translate, .define], text: text, context: nil, sourceLanguage: .automatic, translationLanguage: .german,
            explanationLanguage: .german)
        query.model = model
        return query
    }

    @Test func providerTakesItsAPIsID() {
        let provider = self.provider(HTTPClientStub(replies: [.notHTTP]), api: OpenAIAPI(configuration: .standard))
        #expect(provider.id == .openAI)
        #expect(provider.defaultModel == "")
        #expect(self.provider(HTTPClientStub(replies: [.notHTTP])).defaultModel == "claude-haiku-5-5")
    }

    @Test func combinedLookupMakesOneRequestWithTheStoredKeyAndTheDefaultModel() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        let outcome = try await self.provider(http).lookup(Self.query) { _ in }
        #expect(http.requests.count == 1)
        #expect(http.requests.first?.value(forHTTPHeaderField: "x-api-key") == "sk-ant-api03-test")
        #expect(http.requests.first?.jsonBody["model"] as? String == "claude-haiku-5-5")
        guard case .senses(let senses, _) = outcome else {
            Issue.record("Expected senses")
            return
        }
        #expect(senses.count == 2)
    }

    @Test func lookupAsksTheChosenModel() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        _ = try await self.provider(http).lookup(Self.query(model: "claude-opus-5-5")) { _ in }
        #expect(http.requests.first?.jsonBody["model"] as? String == "claude-opus-5-5")
    }

    @Test func providersWithoutADefaultModelNeedAChosenOne() async {
        self.storeKey("sk-test")
        let http = HTTPClientStub(replies: [.notHTTP])
        await #expect(throws: LookupError.modelNotSelected) {
            try await self.provider(http, api: OpenAIAPI(configuration: .standard)).lookup(Self.query) { _ in }
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test func textBeyondTheLimitIsNotSent() async {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.notHTTP])
        let query = Self.query(model: "", text: String(repeating: "a", count: ClaudeConfiguration.standard.maximumTextLength + 1))
        await #expect(throws: LookupError.textTooLong(limit: 12_000)) {
            try await self.provider(http).lookup(query) { _ in }
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test func textAtTheLimitIsSent() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        let query = Self.query(model: "", text: String(repeating: "a", count: ClaudeConfiguration.standard.maximumTextLength))
        _ = try await self.provider(http).lookup(query) { _ in }
        #expect(http.requests.count == 1)
    }

    @Test func missingKeySendsNothing() async {
        let http = HTTPClientStub(replies: [.notHTTP])
        await #expect(throws: LookupError.missingAPIKey) {
            try await self.provider(http).lookup(Self.query) { _ in }
        }
        await #expect(throws: LookupError.missingAPIKey) {
            try await self.provider(http).models()
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test(arguments: [("", LookupError.missingAPIKey), ("sk-ant-oat01-token", .subscriptionTokenNotSupported)])
    func unusableKeysSendNothing(key: String, error: LookupError) async {
        self.storeKey(key)
        let http = HTTPClientStub(replies: [.notHTTP])
        await #expect(throws: error) {
            try await self.provider(http).lookup(Self.query) { _ in }
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test func unreadableKeychainIsReported() async {
        self.keychain.copyStatus = errSecMissingEntitlement
        await #expect(throws: LookupError.keychainUnavailable) {
            try await self.provider(HTTPClientStub(replies: [.notHTTP])).lookup(Self.query) { _ in }
        }
    }

    @Test(arguments: [
        (HTTPClientStub.Reply.failure(URLError(.notConnectedToInternet)), LookupError.networkUnavailable), (.notHTTP, .unusableResponse),
        (.response(ClaudeFixtures.error(type: "authentication_error"), status: 401, headers: [:]), .rejectedAPIKey),
        (.response(Data(), status: 429, headers: ["retry-after": "7"]), .rateLimited(retryAfter: 7))
    ])
    func failuresAreMapped(reply: HTTPClientStub.Reply, error: LookupError) async {
        self.storeKey("sk-ant-api03-test")
        await #expect(throws: error) {
            try await self.provider(HTTPClientStub(replies: [reply])).lookup(Self.query) { _ in }
        }
    }

    @Test func partialAnswersGrowUntilTheOutcome() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        let partials = Mutex<[PartialAnswer]>([])
        let outcome = try await self.provider(http).lookup(Self.query) { partial in
            partials.withLock { $0.append(partial) }
        }
        let received = partials.withLock { $0 }
        #expect(received.count > 10)
        #expect(zip(received, received.dropFirst()).allSatisfy { $1.text.hasPrefix($0.text) } == true)
        #expect(received.allSatisfy { $0.maximumSenses == 3 } == true)
        let last = try #require(received.last)
        #expect(outcome == .senses(last.senses, reliability: 90))
    }

    @Test func brokenConnectionsFailTheLookup() async {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.interrupted(StreamFixtures.events(ClaudeFixtures.events(answer: "{\"result\"")))])
        await #expect(throws: LookupError.networkUnavailable) {
            try await self.provider(http).lookup(Self.query) { _ in }
        }
    }

    @Test(arguments: [(HTTPClientStub.Reply.failure(URLError(.timedOut)), LookupError.networkUnavailable), (.notHTTP, .unusableResponse)])
    func modelListsWithoutAResponseAreMapped(reply: HTTPClientStub.Reply, error: LookupError) async {
        self.storeKey("sk-ant-api03-test")
        await #expect(throws: error) {
            try await self.provider(HTTPClientStub(replies: [reply])).models()
        }
    }

    @Test func modelsAreListedWithTheStoredKey() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(Self.claudeModels, status: 200, headers: [:])])
        let models = try await self.provider(http).models()
        let effort = EffortSupport(levels: [.low], recommended: .low)
        #expect(models == [ModelInfo(id: "claude-haiku-5-5", name: "Claude Haiku 5.5", effort: effort)])
        #expect(http.requests.first?.url?.absoluteString == "https://api.anthropic.com/v1/models?limit=1000")
        #expect(http.requests.first?.value(forHTTPHeaderField: "x-api-key") == "sk-ant-api03-test")
    }

    @Test func failedModelListsAreMapped() async {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(Data(), status: 401, headers: [:])])
        await #expect(throws: LookupError.rejectedAPIKey) {
            try await self.provider(http).models()
        }
    }
}
