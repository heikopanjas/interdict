/// The progress of one result section.
internal enum SectionState: Equatable, Sendable {
    case loading
    /// The answer is still arriving. These senses may be incomplete.
    case streaming([Sense])
    case loaded(ProviderOutcome)
    case failed(LookupError)
}
