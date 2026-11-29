import Sparkle
import Testing
import UserNotifications

@testable import Interdict

@MainActor
struct UpdateReminderTests {
    struct Refusal: Error {}

    let center = UserNotificationCenterFake()
    let application = ActivationPolicySpy()
    let updater = UpdaterSpy()

    func makeReminder() -> UpdateReminder {
        let reminder = UpdateReminder(center: self.center, application: self.application)
        reminder.updater = self.updater
        return reminder
    }

    @Test func sparkleShowsUpdatesInFocusItself() {
        let reminder = self.makeReminder()
        #expect(reminder.supportsGentleScheduledUpdateReminders == true)
        #expect(reminder.standardUserDriverShouldHandleShowingScheduledUpdate(.empty(), andInImmediateFocus: true) == true)
        #expect(self.center.authorizationRequests.isEmpty == true)
    }

    @Test func updateOutOfFocusIsAnnounced() async {
        let reminder = self.makeReminder()
        #expect(reminder.standardUserDriverShouldHandleShowingScheduledUpdate(.empty(), andInImmediateFocus: false) == false)
        for _ in 0 ..< 1_000 where self.center.addedRequests.isEmpty == true {
            await Task.yield()
        }
        #expect(self.center.addedRequests.map(\.identifier) == [UpdateReminder.notificationIdentifier])
    }

    @Test func announcementNamesTheVersion() async throws {
        await self.makeReminder().announce(version: "1.2.0").value
        #expect(self.center.authorizationRequests == [[.alert, .sound]])
        let request = try #require(self.center.addedRequests.first)
        #expect(request.content.title == "Interdict 1.2.0 is available")
        #expect(request.content.body == "Click to review and install the update.")
        #expect(request.trigger == nil)
    }

    @Test func refusedOrFailedPermissionPostsNothing() async {
        let reminder = self.makeReminder()
        self.center.grantsAuthorization = false
        await reminder.announce(version: "1.2.0").value
        self.center.authorizationError = Refusal()
        await reminder.announce(version: "1.2.0").value
        #expect(self.center.authorizationRequests.count == 2)
        #expect(self.center.addedRequests.isEmpty == true)
    }

    @Test func attentionRemovesTheNotification() {
        self.makeReminder().standardUserDriverDidReceiveUserAttention(forUpdate: .empty())
        #expect(self.center.removedIdentifiers == [UpdateReminder.notificationIdentifier])
    }

    @Test func clickingTheNotificationShowsTheUpdate() async throws {
        let reminder = self.makeReminder()
        let click = try UNNotificationResponse.click(identifier: UpdateReminder.notificationIdentifier)
        await reminder.userNotificationCenter(.current(), didReceive: click)
        #expect(self.application.activationCount == 1)
        #expect(self.updater.checkCount == 1)
    }

    @Test func otherNotificationsAreIgnored() {
        self.makeReminder().open("com.panjas.interdict.other")
        #expect(self.application.activationCount == 0)
        #expect(self.updater.checkCount == 0)
    }
}
