@testable import Interdict

/// A copier that answers with fixed text and counts its uses.
@MainActor
final class SelectionCopierStub: SelectionCopying {
    var text: String?
    private(set) var copyCount = 0

    init(text: String?) {
        self.text = text
    }

    func copySelection() async -> String? {
        self.copyCount += 1
        return self.text
    }
}
