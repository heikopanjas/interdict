import Foundation

@testable import Interdict

/// Stands in for Sparkle's updater and counts the checks it starts. `canCheckForUpdates` is observable, as Sparkle's is.
@MainActor
final class UpdaterSpy: NSObject, UpdaterControlling {
    @objc dynamic var canCheckForUpdates = true
    var automaticallyChecksForUpdates = false
    var automaticallyDownloadsUpdates = false
    private(set) var checkCount = 0

    func checkForUpdates() {
        self.checkCount += 1
    }
}
