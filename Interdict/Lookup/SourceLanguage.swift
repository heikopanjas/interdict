import Foundation

/// The language of the looked-up text, or automatic detection.
internal enum SourceLanguage: String, CaseIterable, Sendable {
    case automatic = "auto"
    case german = "de"
    case english = "en"

    internal var displayName: String {
        switch self {
            case .automatic:
                return String(localized: "Any Language")
            case .german:
                return String(localized: "German")
            case .english:
                return String(localized: "English")
        }
    }

    /// The specific language, or `nil` for automatic detection.
    internal var language: Language? {
        switch self {
            case .automatic:
                return nil
            case .german:
                return .german
            case .english:
                return .english
        }
    }
}
