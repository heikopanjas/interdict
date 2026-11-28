/// The progress of one result section.
internal enum SectionState: Equatable, Sendable {
    case loading
    case loaded(ProviderOutcome)
    case failed(LookupError)
}
