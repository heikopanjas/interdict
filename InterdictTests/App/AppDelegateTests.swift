import AppKit
import CoreServices
import Testing

@testable import Interdict

@MainActor
struct AppDelegateTests {
    let test = TestEnvironment()
    static let launchNotification = Notification(name: NSApplication.didFinishLaunchingNotification)

    func launch(asLoginItem: Bool) -> AppDelegate {
        if asLoginItem == true {
            let event = NSAppleEventDescriptor(
                eventClass: AEEventClass(kCoreEventClass), eventID: kAEOpenApplication, targetDescriptor: nil,
                returnID: AEReturnID(kAutoGenerateReturnID),
                transactionID: AETransactionID(kAnyTransactionID))
            event.setParam(NSAppleEventDescriptor(enumCode: keyAELaunchedAsLogInItem), forKeyword: keyAEPropData)
            self.test.appleEvents.currentAppleEvent = event
        }
        let delegate = AppDelegate(environment: self.test.environment)
        delegate.applicationWillFinishLaunching(Self.launchNotification)
        delegate.applicationDidFinishLaunching(Self.launchNotification)
        return delegate
    }

    @Test func hostApplicationUsesAppDelegate() {
        #expect(NSApplication.shared.delegate is AppDelegate)
    }

    @Test func explicitLaunchOpensManualEntry() {
        let delegate = self.launch(asLoginItem: false)
        defer { delegate.lookupWindow.window.close() }
        #expect(delegate.launchContext == .explicit)
        #expect(delegate.lookupWindow.window.isVisible == true)
        #expect(delegate.lookupWindow.coordinator.state == nil)
        #expect(self.test.application.requestedPolicies == [.regular])
        #expect(self.test.menuHost.mainMenu?.items.isEmpty == false)
    }

    @Test func loginLaunchStaysQuiet() {
        self.test.preferences.showsDockIcon = false
        let delegate = self.launch(asLoginItem: true)
        #expect(delegate.launchContext == .loginItem)
        #expect(delegate.lookupWindow.window.isVisible == false)
        #expect(self.test.application.requestedPolicies == [.accessory])
        #expect(self.test.application.activationCount == 0)
    }

    @Test func shortcutOpensTheLookupWindow() {
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        self.test.shortcuts.press(.lookup)
        #expect(delegate.lookupWindow.window.isVisible == true)
    }

    @Test func reopeningRevealsTheLookupWindow() {
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        #expect(delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false) == false)
        #expect(delegate.lookupWindow.window.isVisible == true)
    }

    @Test func closingTheLastWindowKeepsTheAppRunning() {
        let delegate = self.launch(asLoginItem: true)
        #expect(delegate.applicationShouldTerminateAfterLastWindowClosed(NSApplication.shared) == false)
    }

    @Test func menuActionsOpenTheirWindows() {
        let delegate = self.launch(asLoginItem: true)
        defer {
            delegate.lookupWindow.window.close()
            delegate.settingsWindow.window.close()
        }
        delegate.newLookup(nil)
        #expect(delegate.lookupWindow.window.isVisible == true)
        delegate.showSettings(nil)
        #expect(delegate.settingsWindow.window.isVisible == true)
    }

    @Test func lookupWindowReachesSettings() {
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.settingsWindow.window.close() }
        delegate.lookupWindow.perform(.openSettings)
        #expect(delegate.settingsWindow.window.isVisible == true)
    }
}
