import Foundation

/// The user's settings, stored in a key-value store. Values that are missing or unknown read as the defaults.
@MainActor
internal final class Preferences {
    internal enum Key: String, CaseIterable {
        case showsDockIcon
        case translationProvider
        case definitionProvider
        case sourceLanguage
        case translationLanguage
        case explanationLanguage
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

    /// Whether Interdict may press ⌘C in apps that do not share their selection. Off unless the user turns it on.
    internal var copiesSelectionAsFallback: Bool {
        get {
            return (self.store.object(forKey: Key.copiesSelectionAsFallback.rawValue) as? Bool) ?? false
        }
        set {
            self.store.set(newValue, forKey: Key.copiesSelectionAsFallback.rawValue)
        }
    }

    /// Whether Interdict looks up the clipboard text when it cannot determine a selection. On unless the user turns it off.
    internal var usesClipboardAsFallback: Bool {
        get {
            return (self.store.object(forKey: Key.usesClipboardAsFallback.rawValue) as? Bool) ?? true
        }
        set {
            self.store.set(newValue, forKey: Key.usesClipboardAsFallback.rawValue)
        }
    }

    internal var translationProvider: ProviderID {
        get {
            return self.value(for: .translationProvider, allowed: ProviderID.translationProviders, fallback: .claude)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.translationProvider.rawValue)
        }
    }

    internal var definitionProvider: ProviderID {
        get {
            return self.value(for: .definitionProvider, allowed: ProviderID.definitionProviders, fallback: .claude)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.definitionProvider.rawValue)
        }
    }

    internal var sourceLanguage: SourceLanguage {
        get {
            return self.value(for: .sourceLanguage, allowed: SourceLanguage.allCases, fallback: .automatic)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.sourceLanguage.rawValue)
        }
    }

    internal var translationLanguage: Language {
        get {
            return self.value(for: .translationLanguage, allowed: Language.allCases, fallback: .german)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.translationLanguage.rawValue)
        }
    }

    internal var explanationLanguage: Language {
        get {
            return self.value(for: .explanationLanguage, allowed: Language.allCases, fallback: .german)
        }
        set {
            self.store.set(newValue.rawValue, forKey: Key.explanationLanguage.rawValue)
        }
    }

    private func value<Value: RawRepresentable & Equatable>(for key: Key, allowed: [Value], fallback: Value) -> Value
    where Value.RawValue == String {
        guard let rawValue = self.store.object(forKey: key.rawValue) as? String else {
            return fallback
        }
        guard let value = Value(rawValue: rawValue) else {
            return fallback
        }
        if allowed.contains(value) == false {
            return fallback
        }
        return value
    }
}
