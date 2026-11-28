@testable import Interdict

/// A selection source that answers with a fixed result.
struct SelectionSourceStub: SelectionSource {
    var result: SelectionResult

    func captureSelection() async -> SelectionResult {
        return self.result
    }
}
