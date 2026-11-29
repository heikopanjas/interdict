import Foundation

@testable import Interdict

/// Knows a fixed set of running processes.
@MainActor
struct RunningApplicationLocatorStub: RunningApplicationLocating {
    var bundleIdentifiers: [pid_t: String] = [:]

    func bundleIdentifier(ofProcess processIdentifier: pid_t) -> String? {
        return self.bundleIdentifiers[processIdentifier]
    }
}
