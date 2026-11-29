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

    @Test func shortcutCapturesTheSelectionBeforeActivating() async {
        let selection = GatedSelectionSource(result: .text("yield"))
        self.test.selection = selection
        self.test.preferences.readsSelectedText = true
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }

        let task = delegate.shortcutPressed()
        #expect(delegate.lookupWindow.window.isVisible == false)
        #expect(self.test.application.activationCount == 0)
        selection.open()
        await task.value

        #expect(delegate.lookupWindow.window.isVisible == true)
        #expect(self.test.application.activationCount == 1)
        #expect(delegate.lookupWindow.termView.string == "yield")
        #expect(delegate.lookupWindow.coordinator.state?.request.input.text == "yield")
        #expect(self.test.pasteboard.clearCount == 0)
        #expect(self.test.pasteboard.writtenStrings.isEmpty == true)
    }

    @Test func registeredShortcutCapturesTheSelection() async {
        let selection = GatedSelectionSource(result: .noSelection)
        self.test.selection = selection
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        self.test.shortcuts.press(.lookup)
        #expect(delegate.lookupWindow.window.isVisible == false)
        selection.open()
        await delegate.shortcutPressed().value
        #expect(delegate.lookupWindow.window.isVisible == true)
    }

    @Test(arguments: [
        (SelectionResult.permissionDenied, "Accessibility access"),
        (.unreadable, "does not share its selection")
    ])
    func missingSelectionOpensManualEntryWithTheReason(result: SelectionResult, hint: String) {
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        delegate.show(result)
        #expect(delegate.lookupWindow.window.isVisible == true)
        #expect(delegate.lookupWindow.resultsView.string.contains(hint) == true)
        #expect(delegate.lookupWindow.coordinator.state == nil)
    }

    @Test(arguments: [SelectionResult.noSelection, .copyFailed])
    func nothingSelectedOpensAnEmptyManualEntry(result: SelectionResult) {
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        delegate.show(result)
        #expect(delegate.lookupWindow.window.isVisible == true)
        #expect(delegate.lookupWindow.resultsView.string.isEmpty == true)
        #expect(delegate.lookupWindow.coordinator.state == nil)
    }

    @Test func copyFallbackLooksUpTheCopiedText() async {
        self.test.selection = SelectionSourceStub(result: .unreadable)
        self.test.copier.text = "bond"
        self.test.preferences.readsSelectedText = true
        self.test.preferences.copiesSelectionAsFallback = true
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        await delegate.shortcutPressed().value
        #expect(delegate.lookupWindow.termView.string == "bond")
        #expect(self.test.copier.copyCount == 1)
    }

    @Test func clipboardTextIsLookedUpWhenNoSelectionIsFound() async {
        self.test.selection = SelectionSourceStub(result: .unreadable)
        self.test.clipboard.pasteboard.clearContents()
        self.test.clipboard.pasteboard.setString("dividend", forType: .string)
        self.test.preferences.usesClipboardAsFallback = true
        let delegate = self.launch(asLoginItem: true)
        defer { delegate.lookupWindow.window.close() }
        await delegate.shortcutPressed().value
        #expect(delegate.lookupWindow.termView.string == "dividend")
        #expect(self.test.clipboard.pasteboard.string(forType: .string) == "dividend")
    }

    @Test func accessibilityHintLinkAsksForAccess() {
        let delegate = self.launch(asLoginItem: true)
        delegate.lookupWindow.perform(.openAccessibilitySettings)
        #expect(self.test.urlOpener.openedURLs.count == 1)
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

    @Test func changedKeysReloadTheModelLists() async throws {
        let listing = CountingModelListing()
        self.test.modelListings = [listing]
        let delegate = self.launch(asLoginItem: true)
        let lookup = try #require(delegate.settingsWindow.panes[1] as? LookupSettingsViewController)
        let keys = try #require(delegate.settingsWindow.panes[3] as? APIKeysViewController)
        _ = lookup.view
        #expect(keys.rows.map(\.provider) == [.claude])
        keys.rows[0].onChange()
        for _ in 0 ..< 1_000 where listing.calls < 2 {
            await Task.yield()
        }
        #expect(listing.calls == 2)
    }
}
