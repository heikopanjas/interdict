/// A provider's answer to a lookup.
internal enum ProviderOutcome: Equatable, Sendable {
    /// Senses with translations, explanations, or both. `reliability` is the model's own estimate, from 0 to 100, of how
    /// likely the answer is correct.
    case senses([Sense], reliability: Int)
    /// The provider found nothing for the text.
    case noMatch
}
