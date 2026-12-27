/// A source of translations with definitions or summaries.
internal protocol LookupProvider: Sendable {
    var id: ProviderID { get }

    /// Answers the query. Until then, `onPartial` gets the answer so far each time more of it has arrived, always before this returns.
    func lookup(_ query: ProviderQuery, onPartial: @Sendable (PartialAnswer) -> Void) async throws(LookupError) -> ProviderOutcome
}
