import Foundation

/// Identifies a lookup provider in preferences, routing, and source labels.
internal enum ProviderID: String, CaseIterable, Sendable {
    case claude
    case macOSDictionary = "macos-dictionary"

    /// The providers the user can choose for translations.
    internal static let translationProviders: [ProviderID] = [.claude]

    /// The providers the user can choose for definitions.
    internal static let definitionProviders: [ProviderID] = [.claude, .macOSDictionary]

    /// The name shown in Settings.
    internal var settingsName: String {
        switch self {
            case .claude:
                return String(localized: "Claude")
            case .macOSDictionary:
                return String(localized: "macOS Dictionary (Local)")
        }
    }

    /// The name shown in source labels.
    internal var displayName: String {
        switch self {
            case .claude:
                return String(localized: "Claude")
            case .macOSDictionary:
                return String(localized: "macOS Dictionary")
        }
    }
}
