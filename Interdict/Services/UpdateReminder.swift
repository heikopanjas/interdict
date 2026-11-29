import Foundation
import Sparkle
import UserNotifications

/// Sparkle's gentle reminders. A scheduled check can find an update while Interdict runs without a Dock icon, where Sparkle's
/// window could open behind other apps. Unless Sparkle can show the update in focus, a notification announces it, and a click
/// on the notification brings Sparkle's window to the front.
/// Sparkle calls the user driver delegate on the main thread, which `@preconcurrency` checks at run time.
@MainActor
internal final class UpdateReminder: NSObject, @preconcurrency SPUStandardUserDriverDelegate, UNUserNotificationCenterDelegate {
    internal static let notificationIdentifier = "com.panjas.interdict.update-available"

    /// Set once the updater exists, because Sparkle needs this reminder to create it.
    internal weak var updater: (any UpdaterControlling)?

    private let center: any UserNotificationCentering
    private let application: any ActivationPolicyControlling

    internal init(center: any UserNotificationCentering, application: any ActivationPolicyControlling) {
        self.center = center
        self.application = application
        super.init()
    }

    internal var supportsGentleScheduledUpdateReminders: Bool {
        return true
    }

    internal func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        if immediateFocus == true {
            return true
        }
        self.announce(version: update.displayVersionString)
        return false
    }

    internal func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) -> Void {
        self.center.removeDeliveredNotifications(withIdentifiers: [Self.notificationIdentifier])
    }

    /// Posts the notification for the update. The returned task finishes once it is posted or permission is refused.
    @discardableResult
    internal func announce(version: String) -> Task<Void, Never> {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Interdict \(version) is available")
        content.body = String(localized: "Click to review and install the update.")
        content.sound = .default
        let request = UNNotificationRequest(identifier: Self.notificationIdentifier, content: content, trigger: nil)
        return Task {
            // Interdict asks for permission only once it has an update to announce.
            guard (try? await self.center.requestAuthorization(options: [.alert, .sound])) == true else {
                return
            }
            try? await self.center.add(request)
        }
    }

    nonisolated internal func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let identifier = response.notification.request.identifier
        await self.open(identifier)
    }

    /// Brings Sparkle's window with the pending update to the front when the clicked notification announced it.
    internal func open(_ identifier: String) -> Void {
        guard identifier == Self.notificationIdentifier else {
            return
        }
        self.application.activate()
        self.updater?.checkForUpdates()
    }
}
