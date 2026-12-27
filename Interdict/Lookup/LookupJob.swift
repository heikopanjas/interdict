/// The provider request of a lookup and the section it fills. One model translates and defines a term, or summarizes and
/// translates a passage, in a single request, so each translation stays grouped with its own definition or summary.
internal struct LookupJob: Sendable {
    internal let providerID: ProviderID
    internal let provider: (any LookupProvider)?
    internal let query: ProviderQuery

    internal static func job(for request: LookupRequest, registry: ProviderRegistry) -> LookupJob {
        var query = ProviderQuery(
            tasks: [.translate, .define], text: request.input.text, context: request.input.context, sourceLanguage: request.sourceLanguage,
            translationLanguage: request.translationLanguage, explanationLanguage: request.explanationLanguage)
        query.model = request.model.model
        query.effort = request.model.effort
        return LookupJob(providerID: request.model.provider, provider: registry.provider(for: request.model.provider), query: query)
    }

    /// Runs the job and turns its result into the section's final state.
    internal func run() async -> SectionState {
        guard let provider = self.provider else {
            return .failed(.requestFailed)
        }
        do {
            return .loaded(try await provider.lookup(self.query))
        }
        catch {
            return .failed(error)
        }
    }
}
