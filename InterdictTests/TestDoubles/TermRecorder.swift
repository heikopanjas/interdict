import Synchronization

/// Records the terms a fake dictionary was asked for, from any thread.
final class TermRecorder: Sendable {
    private let terms = Mutex<[String]>([])

    var recorded: [String] {
        return self.terms.withLock { $0 }
    }

    func record(_ term: String) {
        self.terms.withLock { $0.append(term) }
    }
}
