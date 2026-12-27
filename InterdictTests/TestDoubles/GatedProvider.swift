@testable import Interdict

/// A provider that sends its partial answer at once and the outcome only after the test opens its gate, to control the order of results.
final class GatedProvider: LookupProvider {
    let id: ProviderID
    private let outcome: ProviderOutcome
    private let partial: PartialAnswer?
    private let gate: AsyncStream<Void>
    private let opener: AsyncStream<Void>.Continuation

    init(id: ProviderID, outcome: ProviderOutcome, partial: PartialAnswer? = nil) {
        self.id = id
        self.partial = partial
        self.outcome = outcome
        (self.gate, self.opener) = AsyncStream.makeStream(of: Void.self)
    }

    func open() {
        self.opener.yield(())
        self.opener.finish()
    }

    func lookup(_ query: ProviderQuery, onPartial: @Sendable (PartialAnswer) -> Void) async throws(LookupError) -> ProviderOutcome {
        if let partial = self.partial {
            onPartial(partial)
        }
        for await _ in self.gate {
            break
        }
        return self.outcome
    }
}
