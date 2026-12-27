import Synchronization

@testable import Interdict

/// A provider that answers every query with a fixed result, after the given partial answers, and records the queries.
final class StubProvider: LookupProvider {
    let id: ProviderID
    private let result: Result<ProviderOutcome, LookupError>
    private let partials: [PartialAnswer]
    private let recordedQueries = Mutex<[ProviderQuery]>([])

    init(id: ProviderID, result: Result<ProviderOutcome, LookupError>, partials: [PartialAnswer] = []) {
        self.id = id
        self.partials = partials
        self.result = result
    }

    var queries: [ProviderQuery] {
        return self.recordedQueries.withLock { $0 }
    }

    func lookup(_ query: ProviderQuery, onPartial: @Sendable (PartialAnswer) -> Void) async throws(LookupError) -> ProviderOutcome {
        self.recordedQueries.withLock { $0.append(query) }
        for partial in self.partials {
            onPartial(partial)
        }
        return try self.result.get()
    }
}
