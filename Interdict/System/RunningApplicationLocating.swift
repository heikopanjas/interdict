import Foundation

/// Finds the bundle identifier of a running process. `SystemRunningApplicationLocator` is the live locator.
@MainActor
internal protocol RunningApplicationLocating {
    func bundleIdentifier(ofProcess processIdentifier: pid_t) -> String?
}
