import Foundation
import Testing

@testable import Interdict

@MainActor
struct PreferencesTests {
    @Test func defaultsApplyToAnEmptyStore() {
        let preferences = Preferences(store: KeyValueStoreDouble())
        #expect(preferences.showsDockIcon == true)
        #expect(preferences.termModel == .standard)
        #expect(preferences.passageModel == .standard)
        #expect(preferences.sourceLanguage == .automatic)
        #expect(preferences.translationLanguage == .german)
        #expect(preferences.explanationLanguage == .german)
        #expect(preferences.readsSelectedText == false)
        #expect(preferences.copiesSelectionAsFallback == false)
        #expect(preferences.usesClipboardAsFallback == false)
    }

    @Test func valuesRoundTrip() {
        let store = KeyValueStoreDouble()
        let preferences = Preferences(store: store)
        preferences.showsDockIcon = false
        preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-test")
        preferences.passageModel = ModelChoice(provider: .mistral, model: "mistral:test")
        preferences.sourceLanguage = .german
        preferences.translationLanguage = .english
        preferences.explanationLanguage = .english
        preferences.readsSelectedText = true
        preferences.copiesSelectionAsFallback = true
        preferences.usesClipboardAsFallback = true

        #expect(preferences.showsDockIcon == false)
        #expect(preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-test"))
        #expect(preferences.passageModel == ModelChoice(provider: .mistral, model: "mistral:test"))
        #expect(preferences.sourceLanguage == .german)
        #expect(preferences.translationLanguage == .english)
        #expect(preferences.explanationLanguage == .english)
        #expect(preferences.readsSelectedText == true)
        #expect(preferences.copiesSelectionAsFallback == true)
        #expect(preferences.usesClipboardAsFallback == true)
        #expect(Set(store.writtenKeys) == Set(Preferences.Key.allCases.map(\.rawValue)))
    }

    @Test func unknownValuesFallBackToDefaults() {
        let store = KeyValueStoreDouble(values: [
            Preferences.Key.showsDockIcon.rawValue: "yes",
            Preferences.Key.termModel.rawValue: 7,
            Preferences.Key.passageModel.rawValue: "deepl:model",
            Preferences.Key.sourceLanguage.rawValue: 42,
            Preferences.Key.translationLanguage.rawValue: "xx",
            Preferences.Key.explanationLanguage.rawValue: "auto"
        ])
        let preferences = Preferences(store: store)
        #expect(preferences.showsDockIcon == true)
        #expect(preferences.termModel == .standard)
        #expect(preferences.passageModel == .standard)
        #expect(preferences.sourceLanguage == .automatic)
        #expect(preferences.translationLanguage == .german)
        #expect(preferences.explanationLanguage == .german)
    }

    @Test func storedDictionaryChoiceFallsBackToTheStandardModel() {
        let store = KeyValueStoreDouble(values: [Preferences.Key.termModel.rawValue: "macos-dictionary:"])
        #expect(Preferences(store: store).termModel == .standard)
    }

    @Test func valuesPersistAcrossInstances() {
        let temporary = TemporaryUserDefaults()
        let first = Preferences(store: temporary.defaults)
        first.passageModel = ModelChoice(provider: .openAI, model: "gpt-test")
        first.showsDockIcon = false

        let second = Preferences(store: temporary.defaults)
        #expect(second.passageModel == ModelChoice(provider: .openAI, model: "gpt-test"))
        #expect(second.showsDockIcon == false)
    }
}
