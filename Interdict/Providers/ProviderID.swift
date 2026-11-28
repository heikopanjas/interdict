/// Identifies a lookup provider in preferences, routing, and source labels.
internal enum ProviderID: String, CaseIterable, Sendable {
    case claude
    case macOSDictionary = "macos-dictionary"

    /// The providers the user can choose for translations.
    internal static let translationProviders: [ProviderID] = [.claude]

    /// The providers the user can choose for definitions.
    internal static let definitionProviders: [ProviderID] = [.claude, .macOSDictionary]
}
