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
        #expect(preferences.explanationLanguage == .sameAsTranslation)
        #expect(preferences.typographySettings == .standard)
        #expect(preferences.readsSelectedText == false)
        #expect(preferences.copiesSelectionAsFallback == false)
        #expect(preferences.usesClipboardAsFallback == false)
        #expect(preferences.hasLaunchedBefore == false)
    }

    @Test func valuesRoundTrip() {
        let store = KeyValueStoreDouble()
        let preferences = Preferences(store: store)
        preferences.showsDockIcon = false
        preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-test")
        preferences.passageModel = ModelChoice(provider: .claude, model: "claude-test", effort: .high)
        preferences.sourceLanguage = .german
        preferences.translationLanguage = .english
        preferences.explanationLanguage = .english
        preferences.readsSelectedText = true
        preferences.typographySettings = Self.changedTypography
        preferences.copiesSelectionAsFallback = true
        preferences.usesClipboardAsFallback = true
        preferences.hasLaunchedBefore = true

        #expect(preferences.showsDockIcon == false)
        #expect(preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-test"))
        #expect(preferences.passageModel == ModelChoice(provider: .claude, model: "claude-test", effort: .high))
        #expect(preferences.sourceLanguage == .german)
        #expect(preferences.translationLanguage == .english)
        #expect(preferences.explanationLanguage == .english)
        #expect(preferences.readsSelectedText == true)
        #expect(preferences.typographySettings == Self.changedTypography)
        #expect(preferences.copiesSelectionAsFallback == true)
        #expect(preferences.usesClipboardAsFallback == true)
        #expect(preferences.hasLaunchedBefore == true)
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
        #expect(preferences.explanationLanguage == .sameAsTranslation)
    }

    @Test(arguments: ["macos-dictionary:", "mistral:mistral-small-latest"])
    func choicesOfRemovedProvidersFallBackToTheStandardModel(storageValue: String) {
        let store = KeyValueStoreDouble(values: [Preferences.Key.termModel.rawValue: storageValue])
        #expect(Preferences(store: store).termModel == .standard)
    }

    @Test func recommendedEffortIsStoredAsNothing() {
        let store = KeyValueStoreDouble()
        let preferences = Preferences(store: store)
        preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-test", effort: .off)
        #expect(store.values[Preferences.Key.termEffort.rawValue] as? String == "none")
        #expect(preferences.termModel.effort == .off)
        preferences.termModel = ModelChoice(provider: .openAI, model: "gpt-test")
        #expect(store.values[Preferences.Key.termEffort.rawValue] == nil)
        store.set("extreme", forKey: Preferences.Key.termEffort.rawValue)
        #expect(preferences.termModel == ModelChoice(provider: .openAI, model: "gpt-test"))
    }

    static let changedTypography = TypographySettings(
        readingFont: .charter, translationWeight: .bold, textSize: .large, numberStyle: .oldStyle, lineSpacing: .loose,
        paragraphSpacing: .compact, characterSpacing: .tight, alignment: .justified, hyphenation: false, ligatures: false)

    @Test func unknownTypographyValuesResetOnlyTheirChoice() {
        let store = KeyValueStoreDouble(values: [
            Preferences.Key.readingFont.rawValue: "comic-sans",
            Preferences.Key.textSize.rawValue: TextSize.large.rawValue,
            Preferences.Key.hyphenation.rawValue: "no",
            Preferences.Key.ligatures.rawValue: false
        ])
        let settings = Preferences(store: store).typographySettings
        #expect(settings.readingFont == .newYork)
        #expect(settings.textSize == .large)
        #expect(settings.hyphenation == true)
        #expect(settings.ligatures == false)
    }

    @Test func valuesPersistAcrossInstances() {
        let temporary = TemporaryUserDefaults()
        let first = Preferences(store: temporary.defaults)
        first.passageModel = ModelChoice(provider: .openAI, model: "gpt-test")
        first.showsDockIcon = false
        first.typographySettings = Self.changedTypography

        let second = Preferences(store: temporary.defaults)
        #expect(second.passageModel == ModelChoice(provider: .openAI, model: "gpt-test"))
        #expect(second.showsDockIcon == false)
        #expect(second.typographySettings == Self.changedTypography)
    }
}
