import Foundation
import Testing

@testable import Interdict

@MainActor
struct PreferencesTests {
    @Test func defaultsApplyToAnEmptyStore() {
        let preferences = Preferences(store: KeyValueStoreDouble())
        #expect(preferences.showsDockIcon == true)
        #expect(preferences.translationProvider == .claude)
        #expect(preferences.definitionProvider == .claude)
        #expect(preferences.sourceLanguage == .automatic)
        #expect(preferences.translationLanguage == .german)
        #expect(preferences.explanationLanguage == .german)
        #expect(preferences.copiesSelectionAsFallback == false)
        #expect(preferences.usesClipboardAsFallback == true)
    }

    @Test func valuesRoundTrip() {
        let store = KeyValueStoreDouble()
        let preferences = Preferences(store: store)
        preferences.showsDockIcon = false
        preferences.translationProvider = .claude
        preferences.definitionProvider = .macOSDictionary
        preferences.sourceLanguage = .german
        preferences.translationLanguage = .english
        preferences.explanationLanguage = .english
        preferences.copiesSelectionAsFallback = true
        preferences.usesClipboardAsFallback = false

        #expect(preferences.showsDockIcon == false)
        #expect(preferences.translationProvider == .claude)
        #expect(preferences.definitionProvider == .macOSDictionary)
        #expect(preferences.sourceLanguage == .german)
        #expect(preferences.translationLanguage == .english)
        #expect(preferences.explanationLanguage == .english)
        #expect(preferences.copiesSelectionAsFallback == true)
        #expect(preferences.usesClipboardAsFallback == false)
        #expect(Set(store.writtenKeys) == Set(Preferences.Key.allCases.map(\.rawValue)))
    }

    @Test func unknownValuesFallBackToDefaults() {
        let store = KeyValueStoreDouble(values: [
            Preferences.Key.showsDockIcon.rawValue: "yes",
            Preferences.Key.definitionProvider.rawValue: "deepl",
            Preferences.Key.sourceLanguage.rawValue: 42,
            Preferences.Key.translationLanguage.rawValue: "fr",
            Preferences.Key.explanationLanguage.rawValue: "auto"
        ])
        let preferences = Preferences(store: store)
        #expect(preferences.showsDockIcon == true)
        #expect(preferences.definitionProvider == .claude)
        #expect(preferences.sourceLanguage == .automatic)
        #expect(preferences.translationLanguage == .german)
        #expect(preferences.explanationLanguage == .german)
    }

    @Test func providerThatCannotTranslateIsNotATranslationProvider() {
        let store = KeyValueStoreDouble(values: [Preferences.Key.translationProvider.rawValue: ProviderID.macOSDictionary.rawValue])
        #expect(Preferences(store: store).translationProvider == .claude)
    }

    @Test func valuesPersistAcrossInstances() {
        let temporary = TemporaryUserDefaults()
        let first = Preferences(store: temporary.defaults)
        first.definitionProvider = .macOSDictionary
        first.showsDockIcon = false

        let second = Preferences(store: temporary.defaults)
        #expect(second.definitionProvider == .macOSDictionary)
        #expect(second.showsDockIcon == false)
    }
}
