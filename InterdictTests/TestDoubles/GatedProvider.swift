@testable import Interdict

/// A provider that answers only after the test opens its gate, to control the order of results.
final class GatedProvider: LookupProvider {
    let id: ProviderID
    let capabilities: ProviderCapabilities
    private let outcome: ProviderOutcome
    private let gate: AsyncStream<Void>
    private let opener: AsyncStream<Void>.Continuation

    init(id: ProviderID, capabilities: ProviderCapabilities, outcome: ProviderOutcome) {
        self.id = id
        self.capabilities = capabilities
        self.outcome = outcome
        (self.gate, self.opener) = AsyncStream.makeStream(of: Void.self)
    }

    func open() {
        self.opener.yield(())
        self.opener.finish()
    }

    func lookup(_ query: ProviderQuery) async throws(LookupError) -> ProviderOutcome {
        for await _ in self.gate {
            break
        }
        return self.outcome
    }
}
