import Testing

@testable import Interdict

struct UnavailableProviderTests {
    @Test func everyLookupFailsWithoutARequest() async {
        let provider = UnavailableProvider(id: .claude, capabilities: .everything)
        let query = ProviderQuery(
            tasks: [.translate], text: "yield", context: nil, sourceLanguage: .automatic, translationLanguage: .german,
            explanationLanguage: .german)
        await #expect(throws: LookupError.requestFailed) {
            try await provider.lookup(query)
        }
    }
}
