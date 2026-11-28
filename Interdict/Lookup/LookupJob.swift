/// One provider request within a lookup, and the section it fills.
internal struct LookupJob: Sendable {
    internal let kind: SectionKind
    internal let providerID: ProviderID
    internal let provider: (any LookupProvider)?
    internal let query: ProviderQuery

    /// Splits a request into jobs. Both tasks share one combined job when one provider handles both and supports combined lookups.
    internal static func jobs(for request: LookupRequest, registry: ProviderRegistry) -> [LookupJob] {
        let translationProvider = registry.provider(for: request.translationProvider)
        if request.translationProvider == request.definitionProvider {
            if translationProvider?.capabilities.supportsCombinedLookup == true {
                return [
                    Self.job(
                        kind: .combined, providerID: request.translationProvider, provider: translationProvider, tasks: [.translate, .define],
                        request: request)
                ]
            }
        }
        return [
            Self.job(
                kind: .translation, providerID: request.translationProvider, provider: translationProvider, tasks: [.translate], request: request),
            Self.job(
                kind: .definition, providerID: request.definitionProvider, provider: registry.provider(for: request.definitionProvider),
                tasks: [.define],
                request: request)
        ]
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

    private static func job(
        kind: SectionKind, providerID: ProviderID, provider: (any LookupProvider)?, tasks: Set<LookupTask>, request: LookupRequest
    ) -> LookupJob {
        let context = (provider?.capabilities.supportsContext == true) ? request.input.context : nil
        let query = ProviderQuery(
            tasks: tasks, text: request.input.text, context: context, sourceLanguage: request.sourceLanguage,
            translationLanguage: request.translationLanguage,
            explanationLanguage: request.explanationLanguage)
        return LookupJob(kind: kind, providerID: providerID, provider: provider, query: query)
    }
}
