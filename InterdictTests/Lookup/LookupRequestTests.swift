import Testing

@testable import Interdict

@MainActor
struct LookupRequestTests {
    @Test func snapshotCapturesTheCurrentPreferences() throws {
        let preferences = Preferences(store: KeyValueStoreDouble())
        preferences.sourceLanguage = .english
        preferences.translationLanguage = .german
        preferences.explanationLanguage = .english
        preferences.definitionProvider = .macOSDictionary
        let input = try #require(LookupInput(text: "yield"))

        let request = LookupRequest.snapshot(of: input, preferences: preferences)
        preferences.definitionProvider = .claude

        #expect(request.input == input)
        #expect(request.sourceLanguage == .english)
        #expect(request.translationLanguage == .german)
        #expect(request.explanationLanguage == .english)
        #expect(request.translationProvider == .claude)
        #expect(request.definitionProvider == .macOSDictionary)
    }
}
