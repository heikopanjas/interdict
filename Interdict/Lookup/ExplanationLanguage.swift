import Foundation

/// The language of definitions and summaries: the translation language, whichever it is at the time of the lookup, or a specific
/// one. Its raw value is "translation" or the language's code, as stored in the preferences.
internal enum ExplanationLanguage: Hashable, Sendable, CaseIterable, RawRepresentable {
    case sameAsTranslation
    case specific(Language)

    internal static let allCases: [ExplanationLanguage] = [.sameAsTranslation] + Language.allCases.map { .specific($0) }

    internal init?(rawValue: String) {
        if rawValue == "translation" {
            self = .sameAsTranslation
            return
        }
        guard let language = Language(rawValue: rawValue) else {
            return nil
        }
        self = .specific(language)
    }

    internal var rawValue: String {
        switch self {
            case .sameAsTranslation:
                return "translation"
            case .specific(let language):
                return language.rawValue
        }
    }

    internal var displayName: String {
        switch self {
            case .sameAsTranslation:
                return String(localized: "Same as Translation")
            case .specific(let language):
                return language.displayName
        }
    }

    /// The language to explain in when translating into the given language.
    internal func resolved(translationLanguage: Language) -> Language {
        switch self {
            case .sameAsTranslation:
                return translationLanguage
            case .specific(let language):
                return language
        }
    }
}
