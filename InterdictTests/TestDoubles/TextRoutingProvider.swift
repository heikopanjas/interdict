@testable import Interdict

/// Forwards each query to the provider registered for its text, so two lookups can get different answers.
final class TextRoutingProvider: LookupProvider {
    let id: ProviderID
    private let routes: [String: any LookupProvider]

    init(id: ProviderID, routes: [String: any LookupProvider]) {
        self.id = id
        self.routes = routes
    }

    func lookup(_ query: ProviderQuery, onPartial: @Sendable (PartialAnswer) -> Void) async throws(LookupError) -> ProviderOutcome {
        guard let provider = self.routes[query.text] else {
            throw LookupError.requestFailed
        }
        return try await provider.lookup(query, onPartial: onPartial)
    }
}
