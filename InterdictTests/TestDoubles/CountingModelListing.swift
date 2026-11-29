import Synchronization

@testable import Interdict

/// Counts how often its model list is asked for. It lists no models.
final class CountingModelListing: ModelListing {
    let id: ProviderID = .claude
    let defaultModel = ""
    private let count = Mutex(0)

    var calls: Int {
        return self.count.withLock { $0 }
    }

    func models() async throws(LookupError) -> [ModelInfo] {
        self.count.withLock { $0 += 1 }
        return []
    }
}
