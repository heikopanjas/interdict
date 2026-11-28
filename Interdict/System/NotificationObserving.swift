import Foundation

/// Adds and removes notification observers. `NotificationCenter` is the live center.
internal protocol NotificationObserving: AnyObject, Sendable {
    func addObserver(
        forName name: NSNotification.Name?, object obj: Any?, queue: OperationQueue?, using block: @escaping @Sendable (Notification) -> Void
    ) -> any NSObjectProtocol
    func removeObserver(_ observer: Any)
}
