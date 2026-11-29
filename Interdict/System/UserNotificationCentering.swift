import UserNotifications

/// Posts and removes desktop notifications. `UNUserNotificationCenter` is the live center.
@MainActor
internal protocol UserNotificationCentering: AnyObject {
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func add(_ request: UNNotificationRequest) async throws
    func removeDeliveredNotifications(withIdentifiers identifiers: [String]) -> Void
}
