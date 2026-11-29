import UserNotifications

@testable import Interdict

/// Grants or refuses notification permission and records the notifications it is asked to post and remove.
@MainActor
final class UserNotificationCenterFake: UserNotificationCentering {
    var grantsAuthorization = true
    var authorizationError: (any Error)?
    private(set) var authorizationRequests: [UNAuthorizationOptions] = []
    private(set) var addedRequests: [UNNotificationRequest] = []
    private(set) var removedIdentifiers: [String] = []

    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        self.authorizationRequests.append(options)
        if let error = self.authorizationError {
            throw error
        }
        return self.grantsAuthorization
    }

    func add(_ request: UNNotificationRequest) async throws {
        self.addedRequests.append(request)
    }

    func removeDeliveredNotifications(withIdentifiers identifiers: [String]) {
        self.removedIdentifiers.append(contentsOf: identifiers)
    }
}
