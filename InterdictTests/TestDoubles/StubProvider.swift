import Synchronization

@testable import Interdict

/// A provider that answers every query with a fixed result and records the queries.
final class StubProvider: LookupProvider {
    let id: ProviderID
    private let result: Result<ProviderOutcome, LookupError>
    private let recordedQueries = Mutex<[ProviderQuery]>([])

    init(id: ProviderID, result: Result<ProviderOutcome, LookupError>) {
        self.id = id
        self.result = result
    }

    var queries: [ProviderQuery] {
        return self.recordedQueries.withLock { $0 }
    }

    func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome {
        self.recordedQueries.withLock { $0.append(query) }
        return try self.result.get()
    }
}
