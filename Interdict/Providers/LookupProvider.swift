/// A source of translations with definitions or summaries.
internal protocol LookupProvider: Sendable {
    var id: ProviderID { get }

    func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome
}
