import Foundation

/// The user's settings, stored in a key-value store. Values that are missing or unknown read as the defaults.
@MainActor
internal final class Preferences {
    internal enum Key: String, CaseIterable {
        case showsDockIcon
        case termModel
        case passageModel
        case sourceLanguage
        case translationLanguage
        case explanationLanguage
        case readsSelectedText
        case copiesSelectionAsFallback
        case usesClipboardAsFallback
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

    /// The model that translates and defines terms, in one request.
    internal var termModel: ModelChoice {
        get {
            return self.modelChoice(for: .termModel)
        }
        set {
            self.store.set(newValue.storageValue, forKey: Key.termModel.rawValue)
        }
    }

    /// The model that summarizes and translates passages, in one request.
    internal var passageModel: ModelChoice {
        get {
            return self.modelChoice(for: .passageModel)
        }
        set {
            self.store.set(newValue.storageValue, forKey: Key.passageModel.rawValue)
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

    internal var explanationLanguage: Language {
        get {
            return self.value(for: .explanationLanguage, fallback: .german)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.explanationLanguage.rawValue)
        }
    }

    private func modelChoice(for key: Key) -> ModelChoice {
        guard let storageValue = self.store.object(forKey: key.rawValue) as? String else {
            return .standard
        }
        guard let choice = ModelChoice(storageValue: storageValue) else {
            return .standard
        }
        return choice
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
