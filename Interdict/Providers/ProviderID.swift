import Foundation

/// Identifies a lookup provider in preferences, routing, and messages. Settings list the providers in case order.
internal enum ProviderID: String, CaseIterable, Sendable {
    case claude
    case openAI = "openai"
    case mistral

    /// The name used in messages and Settings.
    internal var displayName: String {
        switch self {
            case .claude:
                return String(localized: "Claude")
            case .openAI:
                return String(localized: "OpenAI")
            case .mistral:
                return String(localized: "Mistral")
        }
    }
}
