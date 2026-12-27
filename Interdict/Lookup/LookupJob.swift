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

    /// Runs the job. Partial answers and the final state share one ordered stream, so a partial answer can never follow the final state.
    /// The stream keeps only the newest step that has not been read, so a slow reader skips partial answers but never the final state.
    /// Cancelling the reader cancels the request.
    internal func progress() -> AsyncStream<LookupProgress> {
        return AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let task = Task {
                let state = await self.run { answer in
                    continuation.yield(.partial(answer))
                }
                continuation.yield(.finished(state))
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    private func run(onPartial: @Sendable (PartialAnswer) -> Void) async -> SectionState {
        guard let provider = self.provider else {
            return .failed(.requestFailed)
        }
        do {
            return .loaded(try await provider.lookup(self.query, onPartial: onPartial))
        }
        catch {
            return .failed(error)
        }
    }
}
