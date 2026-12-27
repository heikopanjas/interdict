import Foundation

/// The user's settings, stored in a key-value store. Values that are missing or unknown read as the defaults.
@MainActor
internal final class Preferences {
    internal enum Key: String, CaseIterable {
        case showsDockIcon
        case termModel
        case passageModel
        case termEffort
        case passageEffort
        case sourceLanguage
        case translationLanguage
        case explanationLanguage
        case readingFont
        case translationWeight
        case textSize
        case numberStyle
        case lineSpacing
        case paragraphSpacing
        case characterSpacing
        case textAlignment
        case hyphenation
        case ligatures
        case readsSelectedText
        case copiesSelectionAsFallback
        case usesClipboardAsFallback
        case hasLaunchedBefore
    }

    private let store: any KeyValueStoring

    internal init(store: any KeyValueStoring) {
        self.store = store
    }

    internal var showsDockIcon: Bool {
        get {
            return (self.store.object(forKey: Key.showsDockIcon.rawValue) as? Bool) ?? true
        }
        set {
            self.store.set(newValue, forKey: Key.showsDockIcon.rawValue)
        }
    }

    /// The Typography settings. Each choice is stored on its own, so an unknown value resets only that choice.
    internal var typographySettings: TypographySettings {
        get {
            let standard = TypographySettings.standard
            var settings = TypographySettings()
            settings.readingFont = self.value(for: .readingFont, fallback: standard.readingFont)
            settings.translationWeight = self.value(for: .translationWeight, fallback: standard.translationWeight)
            settings.textSize = self.value(for: .textSize, fallback: standard.textSize)
            settings.numberStyle = self.value(for: .numberStyle, fallback: standard.numberStyle)
            settings.lineSpacing = self.value(for: .lineSpacing, fallback: standard.lineSpacing)
            settings.paragraphSpacing = self.value(for: .paragraphSpacing, fallback: standard.paragraphSpacing)
            settings.characterSpacing = self.value(for: .characterSpacing, fallback: standard.characterSpacing)
            settings.alignment = self.value(for: .textAlignment, fallback: standard.alignment)
            settings.hyphenation = self.flag(for: .hyphenation, fallback: standard.hyphenation)
            settings.ligatures = self.flag(for: .ligatures, fallback: standard.ligatures)
            return settings
        }
        set {
            self.store.set(newValue.readingFont.rawValue, forKey: Key.readingFont.rawValue)
            self.store.set(newValue.translationWeight.rawValue, forKey: Key.translationWeight.rawValue)
            self.store.set(newValue.textSize.rawValue, forKey: Key.textSize.rawValue)
            self.store.set(newValue.numberStyle.rawValue, forKey: Key.numberStyle.rawValue)
            self.store.set(newValue.lineSpacing.rawValue, forKey: Key.lineSpacing.rawValue)
            self.store.set(newValue.paragraphSpacing.rawValue, forKey: Key.paragraphSpacing.rawValue)
            self.store.set(newValue.characterSpacing.rawValue, forKey: Key.characterSpacing.rawValue)
            self.store.set(newValue.alignment.rawValue, forKey: Key.textAlignment.rawValue)
            self.store.set(newValue.hyphenation, forKey: Key.hyphenation.rawValue)
            self.store.set(newValue.ligatures, forKey: Key.ligatures.rawValue)
        }
    }

    /// Whether the shortcut reads the selected text of the active app through Accessibility. Off unless the user turns it on.
    internal var readsSelectedText: Bool {
        get {
            return (self.store.object(forKey: Key.readsSelectedText.rawValue) as? Bool) ?? false
        }
        set {
            self.store.set(newValue, forKey: Key.readsSelectedText.rawValue)
        }
    }

    /// Whether Interdict may press ⌘C in apps that do not share their selection. Off unless the user turns it on.
    internal var copiesSelectionAsFallback: Bool {
        get {
            return (self.store.object(forKey: Key.copiesSelectionAsFallback.rawValue) as? Bool) ?? false
        }
        set {
            self.store.set(newValue, forKey: Key.copiesSelectionAsFallback.rawValue)
        }
    }

    /// Whether Interdict looks up the clipboard text when no selected text is available: while reading selections is off, or when
    /// none was found. Off unless the user turns it on.
    internal var usesClipboardAsFallback: Bool {
        get {
            return (self.store.object(forKey: Key.usesClipboardAsFallback.rawValue) as? Bool) ?? false
        }
        set {
            self.store.set(newValue, forKey: Key.usesClipboardAsFallback.rawValue)
        }
    }

    /// Whether Interdict has launched before. The first launch opens Settings for the initial setup.
    internal var hasLaunchedBefore: Bool {
        get {
            return (self.store.object(forKey: Key.hasLaunchedBefore.rawValue) as? Bool) ?? false
        }
        set {
            self.store.set(newValue, forKey: Key.hasLaunchedBefore.rawValue)
        }
    }

    /// The model that translates and defines terms, in one request.
    internal var termModel: ModelChoice {
        get {
            return self.modelChoice(for: .termModel, effort: .termEffort)
        }
        set {
            self.save(newValue, for: .termModel, effort: .termEffort)
        }
    }

    /// The model that summarizes and translates passages, in one request.
    internal var passageModel: ModelChoice {
        get {
            return self.modelChoice(for: .passageModel, effort: .passageEffort)
        }
        set {
            self.save(newValue, for: .passageModel, effort: .passageEffort)
        }
    }

    internal var sourceLanguage: SourceLanguage {
        get {
            return self.value(for: .sourceLanguage, fallback: .automatic)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.sourceLanguage.rawValue)
        }
    }

    internal var translationLanguage: Language {
        get {
            return self.value(for: .translationLanguage, fallback: .german)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.translationLanguage.rawValue)
        }
    }

    internal var explanationLanguage: ExplanationLanguage {
        get {
            return self.value(for: .explanationLanguage, fallback: .sameAsTranslation)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.explanationLanguage.rawValue)
        }
    }

    /// The recommended effort is stored as nothing, so it follows later recommendations.
    private func save(_ choice: ModelChoice, for key: Key, effort effortKey: Key) -> Void {
        self.store.set(choice.storageValue, forKey: key.rawValue)
        self.store.set(choice.effort?.rawValue, forKey: effortKey.rawValue)
    }

    private func modelChoice(for key: Key, effort effortKey: Key) -> ModelChoice {
        guard let storageValue = self.store.object(forKey: key.rawValue) as? String else {
            return .standard
        }
        let effort = (self.store.object(forKey: effortKey.rawValue) as? String).flatMap { ReasoningEffort(rawValue: $0) }
        guard let choice = ModelChoice(storageValue: storageValue, effort: effort) else {
            return .standard
        }
        return choice
    }

    private func flag(for key: Key, fallback: Bool) -> Bool {
        guard let value = self.store.object(forKey: key.rawValue) as? Bool else {
            return fallback
        }
        return value
    }

    private func value<Value: RawRepresentable>(for key: Key, fallback: Value) -> Value where Value.RawValue == String {
        guard let rawValue = self.store.object(forKey: key.rawValue) as? String else {
            return fallback
        }
        guard let value = Value(rawValue: rawValue) else {
            return fallback
        }
        return value
    }
}
