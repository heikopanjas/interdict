import Foundation

/// Opens URLs, such as System Settings panes. `NSWorkspace` is the live opener.
@MainActor
internal protocol URLOpening: AnyObject {
    @discardableResult func open(_ url: URL) -> Bool
}
