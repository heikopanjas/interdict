@testable import Interdict

/// A selection source that answers only after the test opens its gate, to observe the app while the capture runs.
final class GatedSelectionSource: SelectionSource {
    private let result: SelectionResult
    private let gate: AsyncStream<Void>
    private let opener: AsyncStream<Void>.Continuation

    init(result: SelectionResult) {
        self.result = result
        (self.gate, self.opener) = AsyncStream.makeStream(of: Void.self)
    }

    func open() {
        self.opener.yield(())
        self.opener.finish()
    }

    func captureSelection() async -> SelectionResult {
        for await _ in self.gate {
            break
        }
        return self.result
    }
}
