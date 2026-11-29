import Foundation

/// The menu actions that the app delegate handles.
@MainActor
@objc internal protocol AppMenuActions {
    func newLookup(_ sender: Any?)
    func showSettings(_ sender: Any?)
    func showAbout(_ sender: Any?)
}
