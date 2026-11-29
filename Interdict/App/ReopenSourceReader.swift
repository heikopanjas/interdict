import Foundation

/// Tells a Dock click apart from opening the app again, using the sender of the reopen Apple event. Both send the same event, but
/// only the Dock's comes from the Dock process. Finder, Spotlight, and `open` send it through short-lived helper processes.
@MainActor
internal struct ReopenSourceReader {
    internal static let dockBundleIdentifier = "com.apple.dock"

    internal let events: any AppleEventSenderProviding
    internal let applications: any RunningApplicationLocating

    internal func read() -> ReopenSource {
        guard let sender = self.events.currentAppleEventSender else {
            return .other
        }
        if self.applications.bundleIdentifier(ofProcess: sender) == Self.dockBundleIdentifier {
            return .dock
        }
        return .other
    }
}
