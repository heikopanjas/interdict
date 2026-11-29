import Testing
import UserNotifications

extension UNNotificationResponse {
    /// A click on the notification with the identifier. UserNotifications offers no initializer, so this sets the stored values
    /// that the public properties read. Only tests use it.
    static func click(identifier: String) throws -> UNNotificationResponse {
        let request = UNNotificationRequest(identifier: identifier, content: UNNotificationContent(), trigger: nil)
        let notification = try #require(class_createInstance(UNNotification.self, 0) as? UNNotification)
        notification.setValue(request, forKey: "request")
        notification.setValue(Date(), forKey: "date")
        let response = try #require(class_createInstance(UNNotificationResponse.self, 0) as? UNNotificationResponse)
        response.setValue(notification, forKey: "notification")
        response.setValue(UNNotificationDefaultActionIdentifier, forKey: "actionIdentifier")
        return response
    }
}
