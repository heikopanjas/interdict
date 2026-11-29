import Foundation

@testable import Interdict

/// Counts the app menu actions.
@MainActor
final class MenuActionsSpy: NSObject, AppMenuActions {
    private(set) var newLookupCount = 0
    private(set) var showSettingsCount = 0
    private(set) var showAboutCount = 0

    func newLookup(_ sender: Any?) {
        self.newLookupCount += 1
    }

    func showSettings(_ sender: Any?) {
        self.showSettingsCount += 1
    }

    func showAbout(_ sender: Any?) {
        self.showAboutCount += 1
    }
}
