import Foundation
import Security
import Testing

@testable import Interdict

struct ClaudeProviderTests {
    static let query = ProviderQuery(
        tasks: [.translate, .define], text: "yield", context: nil, sourceLanguage: .automatic, translationLanguage: .german,
        explanationLanguage: .german)
    let keychain = SecItemFake()

    func provider(_ http: HTTPClientStub) -> ClaudeProvider {
        return ClaudeProvider(keychain: KeychainStore(api: self.keychain.api, configuration: .claudeAPIKey), http: http, configuration: .standard)
    }

    func storeKey(_ key: String) {
        self.keychain.copyStatus = errSecSuccess
        self.keychain.copyResult = Data(key.utf8) as CFData
    }

    @Test func claudeDoesEverything() {
        let provider = self.provider(HTTPClientStub(replies: [.notHTTP]))
        #expect(provider.id == .claude)
        #expect(
            provider.capabilities == ProviderCapabilities(canTranslate: true, canDefine: true, supportsCombinedLookup: true, supportsContext: true)
        )
    }

    @Test func combinedLookupMakesOneRequestWithTheStoredKey() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        let outcome = try await self.provider(http).lookup(Self.query)
        #expect(http.requests.count == 1)
        #expect(http.requests.first?.value(forHTTPHeaderField: "x-api-key") == "sk-ant-api03-test")
        guard case .senses(let senses, _) = outcome else {
            Issue.record("Expected senses")
            return
        }
        #expect(senses.count == 2)
    }

    @Test func textBeyondTheLimitIsNotSent() async {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.notHTTP])
        let query = ProviderQuery(
            tasks: [.translate, .define], text: String(repeating: "a", count: ClaudeConfiguration.standard.maximumTextLength + 1), context: nil,
            sourceLanguage: .automatic, translationLanguage: .german, explanationLanguage: .german)
        await #expect(throws: LookupError.textTooLong(limit: 12_000)) {
            try await self.provider(http).lookup(query)
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test func textAtTheLimitIsSent() async throws {
        self.storeKey("sk-ant-api03-test")
        let http = HTTPClientStub(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        let query = ProviderQuery(
            tasks: [.translate, .define], text: String(repeating: "a", count: ClaudeConfiguration.standard.maximumTextLength), context: nil,
            sourceLanguage: .automatic, translationLanguage: .german, explanationLanguage: .german)
        _ = try await self.provider(http).lookup(query)
        #expect(http.requests.count == 1)
    }

    @Test func missingKeySendsNothing() async {
        let http = HTTPClientStub(replies: [.notHTTP])
        await #expect(throws: LookupError.missingAPIKey) {
            try await self.provider(http).lookup(Self.query)
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test(arguments: [("", LookupError.missingAPIKey), ("sk-ant-oat01-token", .subscriptionTokenNotSupported)])
    func unusableKeysSendNothing(key: String, error: LookupError) async {
        self.storeKey(key)
        let http = HTTPClientStub(replies: [.notHTTP])
        await #expect(throws: error) {
            try await self.provider(http).lookup(Self.query)
        }
        #expect(http.requests.isEmpty == true)
    }

    @Test func unreadableKeychainIsReported() async {
        self.keychain.copyStatus = errSecMissingEntitlement
        await #expect(throws: LookupError.keychainUnavailable) {
            try await self.provider(HTTPClientStub(replies: [.notHTTP])).lookup(Self.query)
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
            try await self.provider(HTTPClientStub(replies: [reply])).lookup(Self.query)
        }
    }
}
