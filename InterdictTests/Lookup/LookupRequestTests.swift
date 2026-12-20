import Testing

@testable import Interdict

@MainActor
struct LookupRequestTests {
    @Test func snapshotCapturesTheCurrentPreferences() throws {
        let preferences = Preferences(store: KeyValueStoreDouble())
        preferences.sourceLanguage = .english
        preferences.translationLanguage = .german
        preferences.explanationLanguage = .english
        preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-test")
        preferences.passageModel = ModelChoice(provider: .mistral, model: "mistral-test")
        let input = try #require(LookupInput(text: "yield"))

        let request = LookupRequest.snapshot(of: input, preferences: preferences)
        preferences.termModel = .standard

        #expect(request.input == input)
        #expect(request.sourceLanguage == .english)
        #expect(request.translationLanguage == .german)
        #expect(request.explanationLanguage == .english)
        #expect(request.model == ModelChoice(provider: .openAI, model: "gpt-test"))
    }

    @Test func sameAsTranslationExplainsInTheTranslationLanguage() throws {
        let preferences = Preferences(store: KeyValueStoreDouble())
        preferences.translationLanguage = .japanese
        let input = try #require(LookupInput(text: "yield"))

        let request = LookupRequest.snapshot(of: input, preferences: preferences)

        #expect(preferences.explanationLanguage == .sameAsTranslation)
        #expect(request.explanationLanguage == .japanese)
    }

    @Test func passagesUseThePassageModel() throws {
        let preferences = Preferences(store: KeyValueStoreDouble())
        preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-test")
        preferences.passageModel = ModelChoice(provider: .mistral, model: "mistral-test")
        let input = try #require(LookupInput(text: "One line.\nAnother line."))

        let request = LookupRequest.snapshot(of: input, preferences: preferences)

        #expect(request.model == ModelChoice(provider: .mistral, model: "mistral-test"))
    }
}
