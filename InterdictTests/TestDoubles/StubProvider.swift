import Synchronization

@testable import Interdict

/// A provider that answers every query with a fixed result and records the queries.
final class StubProvider: LookupProvider {
    let id: ProviderID
    let capabilities: ProviderCapabilities
    private let result: Result<ProviderOutcome, LookupError>
    private let recordedQueries = Mutex<[ProviderQuery]>([])

    init(id: ProviderID, capabilities: ProviderCapabilities, result: Result<ProviderOutcome, LookupError>) {
        self.id = id
        self.capabilities = capabilities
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
