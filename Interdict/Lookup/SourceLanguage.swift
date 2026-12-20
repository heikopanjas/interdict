import Foundation

/// The language of the looked-up text: any language, detected by the model, or a specific one. Its raw value is "auto" or the
/// language's code, as stored in the preferences and sent in the request.
internal enum SourceLanguage: Hashable, Sendable, CaseIterable, RawRepresentable {
    case automatic
    case specific(Language)

    internal static let allCases: [SourceLanguage] = [.automatic] + Language.allCases.map { .specific($0) }

    internal init?(rawValue: String) {
        if rawValue == "auto" {
            self = .automatic
            return
        }
        guard let language = Language(rawValue: rawValue) else {
            return nil
        }
        self = .specific(language)
    }

    internal var rawValue: String {
        switch self {
            case .automatic:
                return "auto"
            case .specific(let language):
                return language.rawValue
        }
    }

    internal var displayName: String {
        switch self {
            case .automatic:
                return String(localized: "Any Language")
            case .specific(let language):
                return language.displayName
        }
    }

    /// The input field's placeholder: "Word or phrase" in the source language, or in English for any language.
    internal var wordOrPhrase: String {
        return (self.language ?? .english).wordOrPhrase
    }

    /// The specific language, or `nil` for automatic detection.
    internal var language: Language? {
        switch self {
            case .automatic:
                return nil
            case .specific(let language):
                return language
        }
    }
}
