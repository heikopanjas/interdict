/// A source of translations, definitions, or both.
internal protocol LookupProvider: Sendable {
    var id: ProviderID { get }
    var capabilities: ProviderCapabilities { get }

    func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome
}
