/// The language of the looked-up text, or automatic detection.
internal enum SourceLanguage: String, CaseIterable, Sendable {
    case automatic = "auto"
    case german = "de"
    case english = "en"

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
