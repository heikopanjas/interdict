/// One section of the results, with the provider that fills it.
internal struct LookupSection: Equatable, Sendable {
    internal let provider: ProviderID
    internal var state: SectionState
}
