import AppKit

/// Looks up running processes through `NSRunningApplication`.
@MainActor
internal struct SystemRunningApplicationLocator: RunningApplicationLocating {
    internal func bundleIdentifier(ofProcess processIdentifier: pid_t) -> String? {
        return NSRunningApplication(processIdentifier: processIdentifier)?.bundleIdentifier
    }
}
