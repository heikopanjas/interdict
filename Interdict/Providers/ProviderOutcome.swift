/// A provider's answer to a lookup.
internal enum ProviderOutcome: Equatable, Sendable {
    /// Senses with translations, explanations, or both. `uncertain` is set when the provider was unsure.
    case senses([Sense], uncertain: Bool)
    /// A dictionary entry, shown as plain text.
    case entry(String)
    /// The provider found nothing for the text.
    case noMatch
}
