import Foundation

/// Sparkle's updater as the About tab and the update reminder use it. `SPUUpdater` is the live updater. `canCheckForUpdates`
/// is key-value observable, so the Check for Updates button binds its enabled state to it.
@MainActor
internal protocol UpdaterControlling: NSObjectProtocol {
    var canCheckForUpdates: Bool { get }
    var automaticallyChecksForUpdates: Bool { get set }
    var automaticallyDownloadsUpdates: Bool { get set }
    func checkForUpdates() -> Void
}
